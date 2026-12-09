import 'package:cloud_firestore/cloud_firestore.dart';

/// registered: disahkan (free, atau bayaran diluluskan)
/// pending: tunggu admin semak resit
/// rejected: bayaran ditolak, student boleh daftar semula
/// revoked: dibatalkan oleh admin, student tak boleh daftar semula
enum RegistrationStatus { registered, pending, rejected, revoked }

class RegistrationModel {
  final String id;
  final String eventId;
  final String uid;
  final String studentName;
  final String matricNo;
  final String studentEmail;
  final RegistrationStatus status;
  final bool isPaid;
  final double fee;
  final String? receiptBase64;
  final String eventTitle;
  final String eventVenue;
  final DateTime eventStartAt;
  final DateTime? createdAt;
  final DateTime? checkedInAt;

  /// Points event masa student daftar.
  final int? eventPoints;

  /// Points yang betul betul diberi masa check in.
  final int? pointsAwarded;

  /// Audit revoke. revokeType ialah 'checkin' atau 'registration'.
  final bool checkInRevoked;
  final String? revokeType;
  final String? revokeReason;
  final DateTime? revokedAt;
  final DateTime? revokedCheckedInAt;
  final int? revokedPoints;

  bool get isCheckedIn => checkedInAt != null;
  bool get isRevoked => status == RegistrationStatus.revoked;

  /// Masih memegang slot dalam event (registered atau pending).
  bool get isActive =>
      status == RegistrationStatus.registered ||
          status == RegistrationStatus.pending;

  /// Ada sebarang revoke, sama ada check-in atau pendaftaran.
  bool get hasRevocation => isRevoked || checkInRevoked;

  const RegistrationModel({
    required this.id,
    required this.eventId,
    required this.uid,
    required this.studentName,
    required this.matricNo,
    this.studentEmail = '',
    required this.status,
    required this.isPaid,
    required this.fee,
    this.receiptBase64,
    required this.eventTitle,
    required this.eventVenue,
    required this.eventStartAt,
    required this.createdAt,
    this.checkedInAt,
    this.eventPoints,
    this.pointsAwarded,
    this.checkInRevoked = false,
    this.revokeType,
    this.revokeReason,
    this.revokedAt,
    this.revokedCheckedInAt,
    this.revokedPoints,
  });

  static DateTime? _date(dynamic v) => v is Timestamp ? v.toDate() : null;

  factory RegistrationModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final status = switch (d['status']) {
      'pending' => RegistrationStatus.pending,
      'rejected' => RegistrationStatus.rejected,
      'revoked' => RegistrationStatus.revoked,
      _ => RegistrationStatus.registered,
    };
    return RegistrationModel(
      id: doc.id,
      eventId: (d['eventId'] as String?) ?? '',
      uid: (d['uid'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? '',
      matricNo: (d['matricNo'] as String?) ?? '',
      studentEmail: (d['studentEmail'] as String?) ?? '',
      status: status,
      isPaid: (d['isPaid'] as bool?) ?? false,
      fee: (d['fee'] as num?)?.toDouble() ?? 0,
      receiptBase64: d['receiptBase64'] as String?,
      eventTitle: (d['eventTitle'] as String?) ?? '',
      eventVenue: (d['eventVenue'] as String?) ?? '',
      eventStartAt: _date(d['eventStartAt']) ?? DateTime.now(),
      createdAt: _date(d['createdAt']),
      checkedInAt: _date(d['checkedInAt']),
      eventPoints: (d['eventPoints'] as num?)?.toInt(),
      pointsAwarded: (d['pointsAwarded'] as num?)?.toInt(),
      checkInRevoked: (d['checkInRevoked'] as bool?) ?? false,
      revokeType: d['revokeType'] as String?,
      revokeReason: d['revokeReason'] as String?,
      revokedAt: _date(d['revokedAt']),
      revokedCheckedInAt: _date(d['revokedCheckedInAt']),
      revokedPoints: (d['revokedPoints'] as num?)?.toInt(),
    );
  }
}