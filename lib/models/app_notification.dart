import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  paymentApproved,
  paymentRejected,
  newEvent,
  newPayment,
  newRegistration,
  eventFull,
  eventSoon,
  eventStarting,
  checkInOpen,
  registrationRevoked,
  checkInRevoked,
  accountSuspended,
  accountRestored,
  pointsAdjusted,
  cancellationDeclined,
  cancellationRequest,
  refundCompleted,
  newAnnouncement,
}

/// Satu item dalam inbox loceng, untuk student dan admin.
class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime time;
  final String? eventId;
  final bool read;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    this.eventId,
    this.read = false,
  });

  /// Jenis yang disimpan dalam Firestore (snake_case) ke enum.
  static NotificationType _typeOf(dynamic raw) => switch (raw) {
    'payment_rejected' => NotificationType.paymentRejected,
    'registration_revoked' => NotificationType.registrationRevoked,
    'checkin_revoked' => NotificationType.checkInRevoked,
    'account_suspended' => NotificationType.accountSuspended,
    'account_restored' => NotificationType.accountRestored,
    'points_adjusted' => NotificationType.pointsAdjusted,
    'cancellation_declined' => NotificationType.cancellationDeclined,
    'refund_completed' => NotificationType.refundCompleted,
    _ => NotificationType.paymentApproved,
  };

  /// Dari users/{uid}/notifications (ditulis oleh admin).
  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return AppNotification(
      id: doc.id,
      type: _typeOf(d['type']),
      title: (d['title'] as String?) ?? '',
      body: (d['body'] as String?) ?? '',
      time: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      eventId: d['eventId'] as String?,
      read: (d['read'] as bool?) ?? false,
    );
  }
}