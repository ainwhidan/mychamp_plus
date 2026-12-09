import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import '../models/announcement_model.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../screens/student/announcement_details_screen.dart';
import '../screens/student/student_event_details_screen.dart';
import 'event_service.dart';
import 'student_service.dart';

/// Reminder event yang dijadualkan dalam telefon student (local notification).
/// Berfungsi walaupun app ditutup, tanpa server.
///
/// Untuk setiap event yang student daftar:
/// 1. 12 jam sebelum event bermula
/// 2. Bila event bermula
/// 3. Bila check-in dibuka
///
/// Student boleh matikan mana mana jenis dalam Settings (ReminderPrefs).
class ReminderPrefs {
  final bool before12h;
  final bool atStart;
  final bool checkInOpen;

  const ReminderPrefs({
    this.before12h = true,
    this.atStart = true,
    this.checkInOpen = true,
  });

  bool get anyOn => before12h || atStart || checkInOpen;

  factory ReminderPrefs.fromMap(Map<String, dynamic>? d) => ReminderPrefs(
    before12h: (d?['before12h'] as bool?) ?? true,
    atStart: (d?['atStart'] as bool?) ?? true,
    checkInOpen: (d?['checkInOpen'] as bool?) ?? true,
  );

  Map<String, bool> toMap() => {
    'before12h': before12h,
    'atStart': atStart,
    'checkInOpen': checkInOpen,
  };

  ReminderPrefs copyWith({bool? before12h, bool? atStart, bool? checkInOpen}) =>
      ReminderPrefs(
        before12h: before12h ?? this.before12h,
        atStart: atStart ?? this.atStart,
        checkInOpen: checkInOpen ?? this.checkInOpen,
      );
}

class ReminderService {
  ReminderService._();

  static final navigatorKey = GlobalKey<NavigatorState>();
  static final _plugin = FlutterLocalNotificationsPlugin();

  /// iOS hadkan 64 notification berjadual. 20 event x 3 = 60.
  static const int _maxEvents = 20;

  static bool _ready = false;
  static bool _exact = false;
  static StreamSubscription<List<RegistrationModel>>? _sub;
  static Timer? _debounce;
  static List<RegistrationModel>? _lastRegs;

  /// Pilihan reminder student, dimuatkan dari users/{uid}.reminderPrefs
  static ReminderPrefs prefs = const ReminderPrefs();

  static DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null
        ? null
        : FirebaseFirestore.instance.collection('users').doc(uid);
  }

  static Future<void> loadPrefs() async {
    try {
      final snap = await _userDoc?.get();
      prefs = ReminderPrefs.fromMap(
        snap?.data()?['reminderPrefs'] as Map<String, dynamic>?,
      );
    } catch (_) {
      prefs = const ReminderPrefs();
    }
  }

  /// Simpan pilihan dan terus jadualkan semula reminder.
  static Future<void> savePrefs(ReminderPrefs value) async {
    prefs = value;
    await _userDoc?.update({'reminderPrefs': value.toMap()});
    final regs = _lastRegs;
    if (regs != null) {
      _debounce?.cancel();
      await _sync(regs);
    }
  }

  /// Status kebenaran notifikasi dalam telefon. null kalau tak dapat dikesan.
  static Future<bool?> notificationsEnabled() async {
    if (!_ready) return null;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.areNotificationsEnabled();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return (await ios.checkPermissions())?.isEnabled;
    } catch (_) {}
    return null;
  }

  /// Panggil sekali dalam main() selepas Firebase.initializeApp.
  static Future<void> init() async {
    if (_ready) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _onTap,
      );
      _ready = true;
    } catch (e) {
      debugPrint('[MyChamp] Reminder init failed: $e');
    }
  }

  /// Minta kebenaran notification. iOS tanya sekali sahaja.
  static Future<void> requestPermission() async {
    if (!_ready) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.requestNotificationsPermission();
        // Exact alarm diberi melalui USE_EXACT_ALARM dalam AndroidManifest.
        // Kalau tiada, reminder masih keluar tapi mungkin lewat beberapa minit.
        _exact = await android.canScheduleExactNotifications() ?? false;
      }
    } catch (e) {
      debugPrint('[MyChamp] Reminder permission failed: $e');
    }
  }

  /// Mula segerakkan reminder ikut pendaftaran student. Panggil dari StudentShell.
  static Future<void> startStudentSync() async {
    _sub?.cancel();
    await loadPrefs();
    _sub = StudentService.instance.watchMyRegistrations().listen(
          (regs) {
        _lastRegs = regs;
        // Tunggu sekejap supaya banyak perubahan serentak jadi satu sync
        _debounce?.cancel();
        _debounce = Timer(const Duration(seconds: 2), () => _sync(regs));
      },
      onError: (_) {},
    );
  }

  /// Segerakkan semula, contohnya bila app dibuka semula. Ini tangkap
  /// perubahan masa event oleh admin selepas student mendaftar.
  static void resync() {
    final regs = _lastRegs;
    if (regs == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => _sync(regs));
  }

  /// Berhenti dan buang semua reminder. Panggil masa logout.
  static Future<void> stopAndClear() async {
    await _sub?.cancel();
    _sub = null;
    _lastRegs = null;
    prefs = const ReminderPrefs();
    _debounce?.cancel();
    if (_ready) await _plugin.cancelAll();
  }

  static Future<void> _sync(List<RegistrationModel> regs) async {
    if (!_ready) return;
    try {
      final now = DateTime.now();
      // Pending pun dijadualkan, sebab kebanyakan bayaran akan diluluskan.
      final active = regs
          .where((r) =>
      r.isActive &&
          r.eventStartAt.isAfter(now.subtract(const Duration(hours: 6))))
          .toList()
        ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));

      // Baca event terkini supaya masa ikut perubahan admin
      final events = await Future.wait(
        active.take(_maxEvents).map((r) => EventService.instance.getOne(r.eventId)),
      );

      // Buang reminder event sahaja. Reminder announcement (ID besar) kekal.
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (p.id < _announcementBase) await _plugin.cancel(p.id);
      }
      if (!prefs.anyOn) {
        debugPrint('[MyChamp] Reminders turned off by student');
        return;
      }
      var id = 1;
      for (final e in events.whereType<EventModel>()) {
        if (e.isDraft) continue;
        for (final r in _remindersFor(e)) {
          if (!r.at.isAfter(now)) continue;
          await _schedule(id++, r.title, r.body, r.at, e.id!);
        }
      }
      debugPrint('[MyChamp] Scheduled ${id - 1} reminders');
    } catch (e) {
      debugPrint('[MyChamp] Reminder sync failed: $e');
    }
  }

  static List<({DateTime at, String title, String body})> _remindersFor(
      EventModel e,
      ) {
    final day = Fmt.dateCompact(e.startAt);
    return [
      if (prefs.before12h)
        (
        at: e.startAt.subtract(const Duration(hours: 12)),
        title: 'Event reminder',
        body: '${e.title} starts at ${Fmt.time(e.startAt)} on $day at ${e.venue}.',
        ),
      if (prefs.atStart)
        (
        at: e.startAt,
        title: '${e.title} is starting now',
        body: 'Head to ${e.venue}. Check-in opens at ${Fmt.time(e.checkInOpenAt)}.',
        ),
      if (prefs.checkInOpen)
        (
        at: e.checkInOpenAt,
        title: 'Check-in is open',
        body: e.points > 0
            ? 'Scan the QR at ${e.title} before ${Fmt.time(e.checkInCloseAt)} '
            'to collect ${e.points} MyChamp points.'
            : 'Scan the QR at ${e.title} before '
            '${Fmt.time(e.checkInCloseAt)} to record your attendance.',
        ),
    ];
  }

  static Future<void> _schedule(
      int id,
      String title,
      String body,
      DateTime at,
      String eventId,
      ) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(at, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'event_reminders',
          'Event reminders',
          channelDescription: 'Reminders for events you registered for',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: _exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: eventId,
    );
  }

  // ---------------------------------------------------- Announcement

  /// ID reminder announcement bermula dari sini, supaya tak bertembung
  /// dengan reminder event (yang bermula dari 1).
  static const int _announcementBase = 100000;

  static int _announcementId(String id) =>
      _announcementBase + (id.hashCode & 0xFFFFF);

  static Future<bool> hasAnnouncementReminder(String id) async {
    if (!_ready) return false;
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.any((p) => p.id == _announcementId(id));
    } catch (_) {
      return false;
    }
  }

  /// Hidupkan atau matikan reminder sejam sebelum announcement bermula.
  /// Pulangkan status terkini.
  static Future<bool> setAnnouncementReminder(
      AnnouncementModel a,
      bool on,
      ) async {
    if (!_ready || a.id == null || a.startAt == null) return false;
    final id = _announcementId(a.id!);
    try {
      await _plugin.cancel(id);
      if (!on) return false;
      await requestPermission();
      final now = DateTime.now();
      var at = a.startAt!.subtract(const Duration(hours: 1));
      if (!at.isAfter(now)) at = a.startAt!;
      if (!at.isAfter(now)) return false;
      await _schedule(
        id,
        a.title,
        a.venue != null
            ? 'Starts at ${Fmt.time(a.startAt!)} at ${a.venue}.'
            : 'Starts at ${Fmt.time(a.startAt!)}.',
        at,
        'ann:${a.id}',
      );
      return true;
    } catch (e) {
      debugPrint('[MyChamp] Announcement reminder failed: $e');
      return false;
    }
  }

  /// Tekan notification: buka Event Details atau Announcement.
  static void _onTap(NotificationResponse response) {
    final eventId = response.payload;
    if (eventId == null || eventId.isEmpty) return;
    if (eventId.startsWith('ann:')) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) =>
              AnnouncementDetailsScreen(announcementId: eventId.substring(4)),
        ),
      );
      return;
    }
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => StudentEventDetailsScreen(eventId: eventId),
      ),
    );
  }
}