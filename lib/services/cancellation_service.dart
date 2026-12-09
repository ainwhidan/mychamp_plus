import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/registration_model.dart';
import 'discipline_service.dart';
import 'event_service.dart';

enum CancellationStatus { pending, approved, declined }

/// Status refund untuk event berbayar selepas permintaan diluluskan.
enum RefundStatus { none, pending, refunded }

/// Senarai bank di Malaysia untuk dropdown akaun refund.
const List<String> malaysianBanks = [
  'Maybank',
  'CIMB Bank',
  'Public Bank',
  'RHB Bank',
  'Hong Leong Bank',
  'AmBank',
  'Bank Islam',
  'Bank Rakyat',
  'BSN',
  'Bank Muamalat',
  'Affin Bank',
  'Alliance Bank',
  'Agrobank',
  'OCBC Bank',
  'UOB',
  'HSBC',
  'Standard Chartered',
  'MBSB Bank',
  'Al Rajhi Bank',
  'GXBank',
  'AEON Bank',
  'Boost Bank',
];

/// Butiran akaun bank student untuk refund.
class RefundBank {
  final String bankName;
  final String holderName;
  final String accountNumber;

  const RefundBank({
    required this.bankName,
    required this.holderName,
    required this.accountNumber,
  });

  static RefundBank? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    return RefundBank(
      bankName: (raw['bankName'] as String?) ?? '',
      holderName: (raw['holderName'] as String?) ?? '',
      accountNumber: (raw['accountNumber'] as String?) ?? '',
    );
  }

  Map<String, String> toMap() => {
    'bankName': bankName,
    'holderName': holderName,
    'accountNumber': accountNumber,
  };
}

/// Permintaan student untuk batal pendaftaran.
/// Doc ID sama dengan registration ID, jadi satu pendaftaran hanya ada
/// satu permintaan aktif.
class CancellationRequest {
  final String id;
  final String eventId;
  final String uid;
  final String studentName;
  final String matricNo;
  final String eventTitle;
  final DateTime eventStartAt;
  final bool isPaid;
  final String reason;
  final CancellationStatus status;
  final String? adminNote;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  /// Akaun bank student untuk refund (event berbayar sahaja). Dipadam selepas
  /// refund selesai supaya data kewangan tak disimpan lebih lama dari perlu.
  final RefundBank? refundBank;
  final RefundStatus refundStatus;
  final DateTime? refundedAt;

  const CancellationRequest({
    required this.id,
    required this.eventId,
    required this.uid,
    required this.studentName,
    required this.matricNo,
    required this.eventTitle,
    required this.eventStartAt,
    required this.isPaid,
    required this.reason,
    required this.status,
    this.adminNote,
    this.createdAt,
    this.decidedAt,
    this.refundBank,
    this.refundStatus = RefundStatus.none,
    this.refundedAt,
  });

  static DateTime? _date(dynamic v) => v is Timestamp ? v.toDate() : null;

  factory CancellationRequest.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final d = doc.data() ?? <String, dynamic>{};
    return CancellationRequest(
      id: doc.id,
      eventId: (d['eventId'] as String?) ?? '',
      uid: (d['uid'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? '',
      matricNo: (d['matricNo'] as String?) ?? '',
      eventTitle: (d['eventTitle'] as String?) ?? '',
      eventStartAt: _date(d['eventStartAt']) ?? DateTime.now(),
      isPaid: (d['isPaid'] as bool?) ?? false,
      reason: (d['reason'] as String?) ?? '',
      status: switch (d['status']) {
        'approved' => CancellationStatus.approved,
        'declined' => CancellationStatus.declined,
        _ => CancellationStatus.pending,
      },
      adminNote: d['adminNote'] as String?,
      createdAt: _date(d['createdAt']),
      decidedAt: _date(d['decidedAt']),
      refundBank: RefundBank.fromMap(d['refundBank']),
      refundStatus: switch (d['refundStatus']) {
        'pending' => RefundStatus.pending,
        'refunded' => RefundStatus.refunded,
        _ => RefundStatus.none,
      },
      refundedAt: _date(d['refundedAt']),
    );
  }
}

class CancellationService {
  CancellationService._();
  static final CancellationService instance = CancellationService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('cancellationRequests');

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static int _newestFirst(CancellationRequest a, CancellationRequest b) =>
      (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));

  // ------------------------------------------------------------- Student

  Stream<List<CancellationRequest>> watchMine() => _col
      .where('uid', isEqualTo: _uid ?? '_')
      .snapshots()
      .map((s) =>
  s.docs.map(CancellationRequest.fromDoc).toList()..sort(_newestFirst));

  /// Hantar permintaan. Hanya pendaftaran yang disahkan dan event belum mula.
  Future<void> submit({
    required RegistrationModel reg,
    required String reason,
    RefundBank? refundBank,
  }) async {
    final clean = reason.trim();
    if (clean.length < DisciplineService.minReasonLength) {
      throw const EventException(
        'Please give a clear reason (at least '
            '${DisciplineService.minReasonLength} characters).',
      );
    }
    if (reg.status != RegistrationStatus.registered) {
      throw const EventException(
        'Only confirmed registrations can be cancelled.',
      );
    }
    if (!reg.eventStartAt.isAfter(DateTime.now())) {
      throw const EventException(
        'This event has already started, so it cannot be cancelled.',
      );
    }
    final bank = reg.isPaid ? refundBank : null;
    if (reg.isPaid) {
      if (bank == null || bank.bankName.isEmpty) {
        throw const EventException('Please choose your bank for the refund.');
      }
      if (bank.holderName.trim().length < 3) {
        throw const EventException('Please enter the account holder name.');
      }
      if (!RegExp(r'^[0-9]{8,17}$').hasMatch(bank.accountNumber)) {
        throw const EventException(
          'Account number must be 8 to 17 digits, numbers only.',
        );
      }
    }
    try {
      // set() juga membolehkan student hantar semula selepas ditolak
      await _col.doc(reg.id).set({
        'eventId': reg.eventId,
        'uid': reg.uid,
        'studentName': reg.studentName,
        'matricNo': reg.matricNo,
        'eventTitle': reg.eventTitle,
        'eventStartAt': Timestamp.fromDate(reg.eventStartAt),
        'isPaid': reg.isPaid,
        'reason': clean,
        if (bank != null)
          'refundBank': RefundBank(
            bankName: bank.bankName,
            holderName: bank.holderName.trim().toUpperCase(),
            accountNumber: bank.accountNumber,
          ).toMap(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw EventException(
        e.code == 'permission-denied'
            ? 'This registration cannot be cancelled. It may already have a '
            'pending request.'
            : 'Could not send your request (${e.code}).',
      );
    }
  }

  /// Tarik balik permintaan yang masih pending.
  Future<void> withdraw(String id) async {
    try {
      await _col.doc(id).delete();
    } on FirebaseException catch (e) {
      throw EventException('Could not withdraw the request (${e.code}).');
    }
  }

  // --------------------------------------------------------------- Admin

  Stream<List<CancellationRequest>> watchByStatus(CancellationStatus status) =>
      _col.where('status', isEqualTo: status.name).snapshots().map((s) =>
      s.docs.map(CancellationRequest.fromDoc).toList()..sort(_newestFirst));

  Stream<int> pendingCount() => _col
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.size);

  /// Lulus: revoke pendaftaran (slot dipulangkan, student dimaklumkan
  /// melalui loceng dan email), kemudian tanda permintaan sebagai approved.
  Future<void> approve(CancellationRequest req) async {
    final regSnap = await _db.collection('registrations').doc(req.id).get();
    if (!regSnap.exists) {
      throw const EventException('This registration no longer exists.');
    }
    final reg = RegistrationModel.fromDoc(regSnap);

    if (reg.status == RegistrationStatus.registered) {
      await DisciplineService.instance.revoke(
        reg: reg,
        type: RevokeType.registration,
        reason: 'Cancelled at your request. Your reason: ${req.reason}',
      );
    }

    try {
      await _col.doc(req.id).update({
        'status': 'approved',
        // Event berbayar: tunggu admin buat transfer dan tanda sebagai selesai
        'refundStatus': req.isPaid ? 'pending' : 'none',
        'decidedAt': FieldValue.serverTimestamp(),
        'decidedBy': _uid,
      });
    } on FirebaseException catch (e) {
      throw EventException('Could not update the request (${e.code}).');
    }
  }

  /// Tanda refund dah dibuat. Butiran akaun bank student dipadam serentak.
  Future<void> markRefunded(CancellationRequest req) async {
    if (req.refundStatus != RefundStatus.pending) {
      throw const EventException('This request has no pending refund.');
    }
    final batch = _db.batch();
    batch.update(_col.doc(req.id), {
      'refundStatus': 'refunded',
      'refundedAt': FieldValue.serverTimestamp(),
      'refundedBy': _uid,
      'refundBank': FieldValue.delete(),
    });
    batch.set(
      _db.collection('users').doc(req.uid).collection('notifications').doc(),
      {
        'type': 'refund_completed',
        'title': 'Refund completed',
        'body': 'The refund for ${req.eventTitle} has been transferred to the '
            'bank account you provided. Please allow a few working days for '
            'it to appear.',
        'eventId': req.eventId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw EventException('Could not update the refund (${e.code}).');
    }
  }

  /// Untuk loceng admin: permintaan dalam tempoh terkini.
  Stream<List<CancellationRequest>> watchSince(DateTime from) => _col
      .where('createdAt', isGreaterThan: Timestamp.fromDate(from))
      .snapshots()
      .map((s) => s.docs.map(CancellationRequest.fromDoc).toList());

  /// Tolak dengan nota. Student dimaklumkan melalui loceng.
  Future<void> decline(CancellationRequest req, String note) async {
    final clean = note.trim();
    if (clean.length < DisciplineService.minReasonLength) {
      throw const EventException(
        'Please explain why (at least '
            '${DisciplineService.minReasonLength} characters).',
      );
    }
    final batch = _db.batch();
    batch.update(_col.doc(req.id), {
      'status': 'declined',
      'adminNote': clean,
      'decidedAt': FieldValue.serverTimestamp(),
      'decidedBy': _uid,
    });
    batch.set(
      _db.collection('users').doc(req.uid).collection('notifications').doc(),
      {
        'type': 'cancellation_declined',
        'title': 'Cancellation request declined',
        'body': 'Your request to cancel ${req.eventTitle} was declined, so '
            'your registration stays active. Note: $clean',
        'eventId': req.eventId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw EventException('Could not decline the request (${e.code}).');
    }
  }
}