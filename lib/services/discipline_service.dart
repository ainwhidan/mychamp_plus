import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/registration_model.dart';
import 'email_notifier.dart';
import 'event_service.dart';

/// participation: buang check-in dan tolak points, pendaftaran kekal.
/// registration: batalkan pendaftaran dan pulangkan slot kepada event.
enum RevokeType { participation, registration }

/// Satu rekod pelarasan points manual oleh admin.
class PointAdjustment {
  final String id;
  final int delta;
  final String reason;
  final int pointsBefore;
  final int pointsAfter;
  final DateTime? createdAt;

  const PointAdjustment({
    required this.id,
    required this.delta,
    required this.reason,
    required this.pointsBefore,
    required this.pointsAfter,
    required this.createdAt,
  });

  factory PointAdjustment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return PointAdjustment(
      id: doc.id,
      delta: (d['delta'] as num?)?.toInt() ?? 0,
      reason: (d['reason'] as String?) ?? '',
      pointsBefore: (d['pointsBefore'] as num?)?.toInt() ?? 0,
      pointsAfter: (d['pointsAfter'] as num?)?.toInt() ?? 0,
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Tindakan admin ke atas student: revoke, suspend dan adjust points.
///
/// Setiap tindakan wajib ada sebab, direkod siapa dan bila (audit trail),
/// dan student dimaklumkan melalui loceng. Revoke dan suspend juga dihantar
/// melalui email kerana ia menjejaskan rekod rasmi student.
class DisciplineService {
  DisciplineService._();
  static final DisciplineService instance = DisciplineService._();

  static const int minReasonLength = 10;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? get _adminUid => FirebaseAuth.instance.currentUser?.uid;

  Stream<RegistrationModel?> watchRegistration(String id) => _db
      .collection('registrations')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? RegistrationModel.fromDoc(d) : null);

  /// Sejarah pelarasan points, terbaru dulu. Untuk admin dan student sendiri.
  Stream<List<PointAdjustment>> watchAdjustments(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('pointAdjustments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(PointAdjustment.fromDoc).toList());

  String _checkReason(String reason) {
    final r = reason.trim();
    if (r.length < minReasonLength) {
      throw const EventException(
        'Please give a clear reason (at least $minReasonLength characters).',
      );
    }
    return r;
  }

  void _notify(
      Transaction tx,
      String uid, {
        required String type,
        required String title,
        required String body,
        String? eventId,
      }) {
    tx.set(
      _db.collection('users').doc(uid).collection('notifications').doc(),
      {
        'type': type,
        'title': title,
        'body': body,
        'eventId': ?eventId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  EventException _error(FirebaseException e, String action) => EventException(
    e.code == 'permission-denied'
        ? 'You do not have permission to do this.'
        : 'Could not $action (${e.code}).',
  );

  // ---------------------------------------------------------------- Revoke

  /// Revoke check-in atau pendaftaran dalam satu transaction, supaya points,
  /// bilangan event dan slot sentiasa tepat walaupun ada perubahan serentak.
  Future<void> revoke({
    required RegistrationModel reg,
    required RevokeType type,
    required String reason,
  }) async {
    final cleanReason = _checkReason(reason);
    final regRef = _db.collection('registrations').doc(reg.id);
    final userRef = _db.collection('users').doc(reg.uid);
    final eventRef = _db.collection('events').doc(reg.eventId);

    try {
      await _db.runTransaction((tx) async {
        // Semua bacaan dulu, baru tulis (syarat transaction Firestore)
        final regSnap = await tx.get(regRef);
        final userSnap = await tx.get(userRef);
        final eventSnap = await tx.get(eventRef);

        if (!regSnap.exists) {
          throw const EventException('This registration no longer exists.');
        }
        final cur = RegistrationModel.fromDoc(regSnap);

        if (cur.status != RegistrationStatus.registered) {
          throw const EventException(
            'Only confirmed registrations can be revoked.',
          );
        }
        if (type == RevokeType.participation && !cur.isCheckedIn) {
          throw const EventException(
            'This student has not checked in, so there is no participation '
                'to revoke.',
          );
        }

        final wasCheckedIn = cur.isCheckedIn;
        final deducted = wasCheckedIn ? (cur.pointsAwarded ?? 0) : 0;

        final regUpdate = <String, dynamic>{
          'revokeType':
          type == RevokeType.participation ? 'checkin' : 'registration',
          'revokeReason': cleanReason,
          'revokedAt': FieldValue.serverTimestamp(),
          'revokedBy': _adminUid,
          // Benarkan Apps Script hantar email untuk keputusan baru ni
          'emailedRevoke': FieldValue.delete(),
        };
        // Kekalkan rekod points yang ditolak masa revoke check-in sebelum ni
        if (wasCheckedIn || !cur.checkInRevoked) {
          regUpdate['revokedPoints'] = deducted;
        }
        if (wasCheckedIn) {
          regUpdate['revokedCheckedInAt'] = Timestamp.fromDate(cur.checkedInAt!);
          regUpdate['checkedInAt'] = FieldValue.delete();
          regUpdate['pointsAwarded'] = FieldValue.delete();
        }
        if (type == RevokeType.participation) {
          // Pendaftaran kekal, tapi tak boleh check-in semula
          regUpdate['checkInRevoked'] = true;
        } else {
          regUpdate['status'] = RegistrationStatus.revoked.name;
          regUpdate['previousStatus'] = cur.status.name;
        }
        tx.update(regRef, regUpdate);

        // Tolak points dan bilangan event yang dihadiri
        if (wasCheckedIn && userSnap.exists) {
          final u = userSnap.data() ?? {};
          final points = (u['points'] as num?)?.toInt() ?? 0;
          final attended = (u['eventsAttended'] as num?)?.toInt() ?? 0;
          tx.update(userRef, {
            'points': math.max(0, points - deducted),
            'eventsAttended': math.max(0, attended - 1),
          });
        }

        // Pulangkan slot supaya student lain boleh daftar
        if (type == RevokeType.registration && eventSnap.exists) {
          final count =
              (eventSnap.data()?['registeredCount'] as num?)?.toInt() ?? 0;
          tx.update(eventRef, {'registeredCount': math.max(0, count - 1)});
        }

        final pointsNote = deducted > 0
            ? ' $deducted MyChamp points have been deducted.'
            : '';
        if (type == RevokeType.participation) {
          _notify(
            tx,
            cur.uid,
            type: 'checkin_revoked',
            title: 'Check-in revoked',
            body: 'Your check-in for ${cur.eventTitle} was revoked by the '
                'organiser.$pointsNote Reason: $cleanReason',
            eventId: cur.eventId,
          );
        } else {
          final refund = cur.isPaid
              ? ' If you paid for this event, any refund will be arranged '
              'by the organiser.'
              : '';
          _notify(
            tx,
            cur.uid,
            type: 'registration_revoked',
            title: 'Registration revoked',
            body: 'Your registration for ${cur.eventTitle} was revoked by the '
                'organiser.$pointsNote$refund Reason: $cleanReason',
            eventId: cur.eventId,
          );
        }
      });

      EmailNotifier.revocation(reg.id);
    } on FirebaseException catch (e) {
      throw _error(e, 'revoke');
    }
  }

  // --------------------------------------------------------------- Suspend

  /// Gantung akaun (tak boleh daftar event baru) atau tarik balik gantungan.
  /// Student masih boleh log masuk dan lihat rekod sendiri.
  Future<void> setSuspended({
    required String uid,
    required bool suspend,
    required String reason,
  }) async {
    final cleanReason = _checkReason(reason);
    final userRef = _db.collection('users').doc(uid);

    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(userRef);
        if (!snap.exists) {
          throw const EventException('This student no longer exists.');
        }
        final already = (snap.data()?['suspended'] as bool?) ?? false;
        if (already == suspend) {
          throw EventException(
            suspend
                ? 'This account is already suspended.'
                : 'This account is not suspended.',
          );
        }

        tx.update(
          userRef,
          suspend
              ? {
            'suspended': true,
            'suspendReason': cleanReason,
            'suspendedAt': FieldValue.serverTimestamp(),
            'suspendedBy': _adminUid,
            'emailedAccount': FieldValue.delete(),
          }
              : {
            'suspended': false,
            'liftReason': cleanReason,
            'liftedAt': FieldValue.serverTimestamp(),
            'liftedBy': _adminUid,
            'emailedAccount': FieldValue.delete(),
          },
        );

        _notify(
          tx,
          uid,
          type: suspend ? 'account_suspended' : 'account_restored',
          title: suspend ? 'Account suspended' : 'Suspension lifted',
          body: suspend
              ? 'Your MyChamp+ account has been suspended, so you cannot '
              'register for new events. Your existing records and points '
              'are kept. Reason: $cleanReason'
              : 'Your MyChamp+ account is active again. You can register for '
              'events as usual. Note: $cleanReason',
        );
      });

      EmailNotifier.accountStatus(uid);
    } on FirebaseException catch (e) {
      throw _error(e, 'update this account');
    }
  }

  // --------------------------------------------------------- Adjust points

  /// Tambah (delta positif) atau tolak (delta negatif) points secara manual,
  /// contohnya bila student hadir tapi tak dapat check-in kerana masalah
  /// teknikal. Setiap pelarasan disimpan dalam pointAdjustments.
  Future<int> adjustPoints({
    required String uid,
    required int delta,
    required String reason,
  }) async {
    final cleanReason = _checkReason(reason);
    if (delta == 0) {
      throw const EventException('Enter an amount greater than 0.');
    }
    if (delta.abs() > 500) {
      throw const EventException('One adjustment cannot exceed 500 points.');
    }
    final userRef = _db.collection('users').doc(uid);

    try {
      return await _db.runTransaction<int>((tx) async {
        final snap = await tx.get(userRef);
        if (!snap.exists) {
          throw const EventException('This student no longer exists.');
        }
        final before = (snap.data()?['points'] as num?)?.toInt() ?? 0;
        final after = before + delta;
        if (after < 0) {
          throw EventException(
            'Points cannot go below 0. This student has $before points.',
          );
        }

        tx.update(userRef, {'points': after});
        tx.set(userRef.collection('pointAdjustments').doc(), {
          'delta': delta,
          'reason': cleanReason,
          'pointsBefore': before,
          'pointsAfter': after,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': _adminUid,
        });

        final added = delta > 0;
        _notify(
          tx,
          uid,
          type: 'points_adjusted',
          title: added ? 'Points added' : 'Points deducted',
          body: '${added ? '+' : ''}$delta MyChamp points '
              '${added ? 'were added to' : 'were deducted from'} your account. '
              'Reason: $cleanReason',
        );
        return after;
      });
    } on FirebaseException catch (e) {
      throw _error(e, 'adjust points');
    }
  }
}