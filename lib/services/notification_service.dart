import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/announcement_model.dart';
import '../models/app_notification.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import 'admin_badge_service.dart';
import 'announcement_service.dart';
import 'cancellation_service.dart';
import 'event_service.dart';
import 'student_service.dart';

/// Inbox loceng. Plan Spark tiada server, jadi:
/// - Notification payment ditulis oleh app admin masa approve atau reject.
/// - Event baru dan notification admin dikira terus dari data Firestore.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String adminKey = 'notifications';
  static const Duration _window = Duration(days: 14);

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(_uid);

  CollectionReference<Map<String, dynamic>> get _inbox =>
      _userDoc.collection('notifications');

  // ================= STUDENT =================

  /// Senarai penuh inbox student: payment, event baru, dan reminder event
  /// yang student daftar (12 jam sebelum, event mula, check-in dibuka).
  Stream<List<AppNotification>> watchStudentInbox() {
    final personal = _inbox
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map(AppNotification.fromDoc).toList());

    final base = _combine3<List<AppNotification>, List<EventModel>, DateTime,
        (List<AppNotification>, List<EventModel>, DateTime)>(
      personal,
      EventService.instance.watchPublicEvents(),
      _studentLastSeen(),
          (a, b, c) => (a, b, c),
    );

    // Tick setiap 30 saat supaya reminder muncul tepat bila masanya tiba
    final ticker = Stream<int>.periodic(const Duration(seconds: 30), (i) => i)
        .map((_) => DateTime.now());
    final clock = _combine2<List<_RegEvent>, DateTime, List<_RegEvent>>(
      _registeredEvents(),
      _startNow(ticker),
          (list, _) => list,
    );

    // Announcement digabung bersama reminder supaya tak perlu gabung 4 stream
    final clockAndNews = _combine2<List<_RegEvent>, List<AnnouncementModel>,
        (List<_RegEvent>, List<AnnouncementModel>)>(
      clock,
      AnnouncementService.instance.watchPublished(),
          (a, b) => (a, b),
    );

    return _combine2<(List<AppNotification>, List<EventModel>, DateTime),
        (List<_RegEvent>, List<AnnouncementModel>), List<AppNotification>>(
        base, clockAndNews, (b, c) {
      final (items, events, seen) = b;
      final (regEvents, announcements) = c;
      final all = [
        ...items,
        ..._newEventItems(events, seen),
        ..._reminderItems(regEvents, seen),
        ..._announcementItems(announcements, seen),
      ]..sort((x, y) => y.time.compareTo(x.time));
      return all;
    });
  }

  static Stream<DateTime> _startNow(Stream<DateTime> ticker) async* {
    yield DateTime.now();
    yield* ticker;
  }

  /// Event untuk pendaftaran student (Registered atau Pending) dalam 14 hari
  /// terakhir hingga akan datang. Termasuk event Private.
  Stream<List<_RegEvent>> _registeredEvents() =>
      StudentService.instance.watchMyRegistrations().asyncMap((regs) async {
        final from = DateTime.now().subtract(_window);
        final active = regs
            .where((r) =>
        r.isActive &&
            r.eventStartAt.isAfter(from))
            .take(30)
            .toList();
        final events = await Future.wait(
          active.map((r) => EventService.instance.getOne(r.eventId)),
        );
        return [
          for (var i = 0; i < active.length; i++)
            if (events[i] != null && !events[i]!.isDraft)
              _RegEvent(active[i], events[i]!),
        ];
      });

  List<AppNotification> _reminderItems(List<_RegEvent> list, DateTime seen) {
    final now = DateTime.now();
    final from = now.subtract(_window);
    final items = <AppNotification>[];

    void add(String key, NotificationType type, DateTime time, String title,
        String body, String eventId) {
      // Hanya bila masanya dah tiba, dan dalam 14 hari terakhir
      if (time.isAfter(now) || time.isBefore(from)) return;
      items.add(AppNotification(
        id: '${key}_$eventId',
        type: type,
        title: title,
        body: body,
        time: time,
        eventId: eventId,
        read: !time.isAfter(seen),
      ));
    }

    for (final x in list) {
      final e = x.event;
      final id = e.id!;
      add(
        'soon',
        NotificationType.eventSoon,
        e.startAt.subtract(const Duration(hours: 12)),
        'Event reminder',
        '${e.title} starts at ${_time(e.startAt)} at ${e.venue}.',
        id,
      );
      add(
        'start',
        NotificationType.eventStarting,
        e.startAt,
        '${e.title} is starting now',
        'Head to ${e.venue}. Check-in opens at ${_time(e.checkInOpenAt)}.',
        id,
      );
      if (x.reg.status == RegistrationStatus.registered) {
        add(
          'checkin',
          NotificationType.checkInOpen,
          e.checkInOpenAt,
          'Check-in is open',
          x.reg.isCheckedIn
              ? 'You checked in to ${e.title}.'
              : e.points > 0
              ? 'Scan the QR at ${e.title} before '
              '${_time(e.checkInCloseAt)} to collect ${e.points} '
              'MyChamp points.'
              : 'Scan the QR at ${e.title} before '
              '${_time(e.checkInCloseAt)} to record your attendance.',
          id,
        );
      }
    }
    return items;
  }

  static String _time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// Nombor badge loceng student.
  Stream<int> watchStudentUnread() => watchStudentInbox()
      .map((list) => list.where((n) => !n.read).length);

  /// Dipanggil bila student buka inbox: semua jadi "dah baca".
  Future<void> markStudentInboxRead() async {
    try {
      final unread = await _inbox.where('read', isEqualTo: false).get();
      final batch = _db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'read': true});
      }
      batch.update(_userDoc, {'lastSeenNewEvents': FieldValue.serverTimestamp()});
      await batch.commit();
    } catch (_) {
      // Tak kritikal
    }
  }

  Stream<DateTime> _studentLastSeen() => _userDoc.snapshots().map((doc) {
    final value = doc.data()?['lastSeenNewEvents'];
    return value is Timestamp
        ? value.toDate()
        : DateTime.now().subtract(const Duration(days: 7));
  });

  /// Announcement yang dipublish dalam 14 hari terakhir.
  List<AppNotification> _announcementItems(
      List<AnnouncementModel> list,
      DateTime seen,
      ) {
    final from = DateTime.now().subtract(_window);
    return [
      for (final a in list)
        if ((a.publishedAt ?? a.createdAt) != null &&
            (a.publishedAt ?? a.createdAt)!.isAfter(from))
          AppNotification(
            id: 'ann_${a.id}',
            type: NotificationType.newAnnouncement,
            title: 'Announcement: ${a.title}',
            body: a.startAt != null
                ? 'Open to everyone on ${_date(a.startAt!)}. No registration needed.'
                : 'Tap to read the full announcement.',
            time: (a.publishedAt ?? a.createdAt)!,
            eventId: a.id,
            read: !(a.publishedAt ?? a.createdAt)!.isAfter(seen),
          ),
    ];
  }

  static String _date(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  List<AppNotification> _newEventItems(List<EventModel> events, DateTime seen) {
    final now = DateTime.now();
    final from = now.subtract(_window);
    return events
        .where((e) =>
    e.createdAt != null &&
        e.createdAt!.isAfter(from) &&
        e.endAt.isAfter(now))
        .map((e) => AppNotification(
      id: 'event_${e.id}',
      type: NotificationType.newEvent,
      title: 'New event: ${e.title}',
      body: e.points > 0
          ? '${e.points} MyChamp points. Tap to see details and register.'
          : 'Tap to see details and register.',
      time: e.createdAt!,
      eventId: e.id,
      read: !e.createdAt!.isAfter(seen),
    ))
        .toList();
  }

  // ================= ADMIN =================

  /// Inbox admin: bayaran baru, pendaftaran baru, event penuh dan
  /// permintaan batal pendaftaran.
  Stream<List<AppNotification>> watchAdminInbox(DateTime seen) {
    final from = Timestamp.fromDate(DateTime.now().subtract(_window));
    final regs = _db
        .collection('registrations')
        .where('createdAt', isGreaterThan: from)
        .snapshots()
        .map((s) => s.docs.map(RegistrationModel.fromDoc).toList());
    final events = EventService.instance.watchAll();
    final cancels = CancellationService.instance
        .watchSince(DateTime.now().subtract(_window));

    return _combine3<List<RegistrationModel>, List<EventModel>,
        List<CancellationRequest>, List<AppNotification>>(
        regs, events, cancels, (regList, eventList, cancelList) {
      final items = <AppNotification>[];

      // Permintaan batal pendaftaran dari student
      for (final c in cancelList) {
        final time = c.createdAt;
        if (time == null) continue;
        items.add(AppNotification(
          id: 'cancel_${c.id}',
          type: NotificationType.cancellationRequest,
          title: 'Cancellation request',
          body: '${c.studentName} asked to cancel ${c.eventTitle}.',
          time: time,
          eventId: c.eventId,
          read: !time.isAfter(seen),
        ));
      }

      for (final r in regList) {
        final time = r.createdAt;
        if (time == null) continue;
        final isPayment = r.isPaid && r.status == RegistrationStatus.pending;
        items.add(AppNotification(
          id: 'reg_${r.id}',
          type: isPayment
              ? NotificationType.newPayment
              : NotificationType.newRegistration,
          title: isPayment ? 'New payment to review' : 'New registration',
          body: isPayment
              ? '${r.studentName} submitted ${_money(r.fee)} for ${r.eventTitle}.'
              : '${r.studentName} registered for ${r.eventTitle}.',
          time: time,
          eventId: r.eventId,
          read: !time.isAfter(seen),
        ));
      }

      // Event penuh: masa = pendaftaran terakhir untuk event tu
      for (final e in eventList) {
        if (e.capacity <= 0 || e.registeredCount < e.capacity) continue;
        final last = regList
            .where((r) => r.eventId == e.id && r.createdAt != null)
            .map((r) => r.createdAt!)
            .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
        if (last == null) continue;
        items.add(AppNotification(
          id: 'full_${e.id}',
          type: NotificationType.eventFull,
          title: 'Event is full',
          body: '${e.title} has reached ${e.registeredCount}/${e.capacity} participants.',
          time: last,
          eventId: e.id,
          read: !last.isAfter(seen),
        ));
      }

      items.sort((a, b) => b.time.compareTo(a.time));
      return items;
    });
  }

  Future<DateTime> adminLastSeen() =>
      AdminBadgeService.instance.lastSeen(adminKey);

  Future<void> markAdminInboxRead() =>
      AdminBadgeService.instance.markSeen(adminKey);

  static String _money(double v) => 'RM ${v.toStringAsFixed(2)}';

  // ================= HELPERS =================

  /// Gabung dua stream tanpa package tambahan.
  static Stream<R> _combine2<A, B, R>(
      Stream<A> a,
      Stream<B> b,
      R Function(A, B) combine,
      ) {
    late StreamController<R> controller;
    StreamSubscription<A>? subA;
    StreamSubscription<B>? subB;
    A? lastA;
    B? lastB;
    var hasA = false, hasB = false;

    void emit() {
      if (hasA && hasB) controller.add(combine(lastA as A, lastB as B));
    }

    controller = StreamController<R>(
      onListen: () {
        subA = a.listen((v) {
          lastA = v;
          hasA = true;
          emit();
        }, onError: controller.addError);
        subB = b.listen((v) {
          lastB = v;
          hasB = true;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await subA?.cancel();
        await subB?.cancel();
      },
    );
    return controller.stream;
  }

  static Stream<R> _combine3<A, B, C, R>(
      Stream<A> a,
      Stream<B> b,
      Stream<C> c,
      R Function(A, B, C) combine,
      ) {
    final ab = _combine2<A, B, (A, B)>(a, b, (x, y) => (x, y));
    return _combine2<(A, B), C, R>(ab, c, (xy, z) => combine(xy.$1, xy.$2, z));
  }
}

class _RegEvent {
  final RegistrationModel reg;
  final EventModel event;
  const _RegEvent(this.reg, this.event);
}