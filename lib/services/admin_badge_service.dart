import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Nombor badge untuk Quick Management admin.
class AdminBadgeService {
  AdminBadgeService._();
  static final AdminBadgeService instance = AdminBadgeService._();

  static const String participations = 'participations';
  static const String students = 'students';

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? get _adminDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  /// Bayaran yang belum disemak. Hanya event berbayar boleh jadi pending.
  Stream<int> pendingPayments() => _db
      .collection('registrations')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.length);

  /// Event yang bermula hari ini.
  Stream<int> eventsToday() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return _db
        .collection('events')
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((s) => s.docs.length);
  }

  /// Pendaftaran baru sejak masa yang diberi.
  Stream<int> newRegistrationsSince(DateTime since) => _db
      .collection('registrations')
      .where('createdAt', isGreaterThan: Timestamp.fromDate(since))
      .snapshots()
      .map((s) => s.docs.length);

  /// Student baru sejak masa yang diberi.
  Stream<int> newStudentsSince(DateTime since) => _db
      .collection('users')
      .where('createdAt', isGreaterThan: Timestamp.fromDate(since))
      .snapshots()
      .map((s) => s.docs.where((d) => d.data()['role'] == 'student').length);

  /// Bila admin kali terakhir buka skrin tu. Default 7 hari lepas.
  Future<DateTime> lastSeen(String key) async {
    final fallback = DateTime.now().subtract(const Duration(days: 7));
    final ref = _adminDoc;
    if (ref == null) return fallback;
    try {
      final snap = await ref.get();
      final value = (snap.data()?['lastSeen'] as Map?)?[key];
      return value is Timestamp ? value.toDate() : fallback;
    } catch (_) {
      return fallback;
    }
  }

  /// Tanda skrin dah dibuka, supaya badge "baru" kosong semula.
  Future<void> markSeen(String key) async {
    final ref = _adminDoc;
    if (ref == null) return;
    try {
      await ref.set({
        'lastSeen': {key: FieldValue.serverTimestamp()},
      }, SetOptions(merge: true));
    } catch (_) {
      // Tak kritikal
    }
  }
}