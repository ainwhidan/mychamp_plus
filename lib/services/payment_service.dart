import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/registration_model.dart';
import 'email_notifier.dart';
import 'event_service.dart';

/// Admin: semak resit dan sahkan atau tolak bayaran.
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Semua registration untuk event berbayar, yang paling baru dulu.
  /// Bagi eventId kalau nak tapis satu event sahaja.
  Stream<List<RegistrationModel>> watchPaidRegistrations({String? eventId}) {
    Query<Map<String, dynamic>> query =
    _db.collection('registrations').where('isPaid', isEqualTo: true);
    if (eventId != null) query = query.where('eventId', isEqualTo: eventId);
    return query.snapshots().map((snap) {
      final list = snap.docs.map(RegistrationModel.fromDoc).toList()
        ..sort((a, b) => (b.createdAt ?? b.eventStartAt)
            .compareTo(a.createdAt ?? a.eventStartAt));
      return list;
    });
  }

  /// Semua registration untuk satu event (free dan berbayar), ikut nama student.
  Stream<List<RegistrationModel>> watchEventRegistrations(String eventId) => _db
      .collection('registrations')
      .where('eventId', isEqualTo: eventId)
      .snapshots()
      .map((snap) {
    final list = snap.docs.map(RegistrationModel.fromDoc).toList()
      ..sort((a, b) => a.studentName
          .toLowerCase()
          .compareTo(b.studentName.toLowerCase()));
    return list;
  });

  /// Tukar status bayaran dan kemas kini slot event dalam satu transaction.
  ///
  /// Pending atau Approved ke Rejected: slot dikembalikan (count tolak 1).
  /// Rejected ke Approved: ambil slot semula, gagal kalau event dah penuh.
  /// Pending ke Approved: slot dah dikira masa student daftar, tiada perubahan.
  Future<void> updateStatus(
      RegistrationModel reg,
      RegistrationStatus newStatus,
      ) async {
    if (reg.status == newStatus) return;

    final regRef = _db.collection('registrations').doc(reg.id);
    final eventRef = _db.collection('events').doc(reg.eventId);

    try {
      await _db.runTransaction((tx) async {
        final regSnap = await tx.get(regRef);
        final eventSnap = await tx.get(eventRef);
        if (!regSnap.exists) {
          throw const EventException('This registration no longer exists.');
        }

        final current = RegistrationModel.fromDoc(regSnap);
        final wasCounted = current.status != RegistrationStatus.rejected;
        final willCount = newStatus != RegistrationStatus.rejected;

        if (eventSnap.exists && wasCounted != willCount) {
          final data = eventSnap.data() ?? {};
          final count = (data['registeredCount'] as num?)?.toInt() ?? 0;
          final capacity = (data['capacity'] as num?)?.toInt() ?? 0;

          if (willCount && capacity > 0 && count >= capacity) {
            throw const EventException(
              'This event is already full. Increase the participant limit first.',
            );
          }
          final next = willCount ? count + 1 : (count > 0 ? count - 1 : 0);
          tx.update(eventRef, {'registeredCount': next});
        }

        tx.update(regRef, {
          'status': newStatus.name,
          'verifiedAt': FieldValue.serverTimestamp(),
          'verifiedBy': FirebaseAuth.instance.currentUser?.uid,
          // Keputusan baru, jadi benarkan email baru dihantar
          'emailedStatus': FieldValue.delete(),
        });

        // Notification dalam inbox loceng student
        if (newStatus != RegistrationStatus.pending) {
          final approved = newStatus == RegistrationStatus.registered;
          tx.set(
            _db
                .collection('users')
                .doc(current.uid)
                .collection('notifications')
                .doc(),
            {
              'type': approved ? 'payment_approved' : 'payment_rejected',
              'title': approved ? 'Payment approved' : 'Payment rejected',
              'body': approved
                  ? 'Your payment for ${current.eventTitle} has been verified. '
                  'You are now registered.'
                  : 'Your payment for ${current.eventTitle} was not verified. '
                  'You can register again if slots are available.',
              'eventId': current.eventId,
              'read': false,
              'createdAt': FieldValue.serverTimestamp(),
            },
          );
        }
      });

      // Email kepada student bila bayaran diluluskan atau ditolak.
      // Tak ditunggu, supaya skrin admin tak tersekat kalau email lambat.
      if (newStatus != RegistrationStatus.pending) {
        EmailNotifier.paymentStatusChanged(reg.id);
      }
    } on FirebaseException catch (e) {
      throw EventException(
        e.code == 'permission-denied'
            ? 'You do not have permission to do this.'
            : 'Could not update payment (${e.code}).',
      );
    }
  }
}