import 'package:cloud_firestore/cloud_firestore.dart';

enum EventStatus { draft, published }

enum EventPhase { upcoming, today, completed }

/// Public: semua student nampak. Private: hanya boleh dibuka guna invite code.
enum EventVisibility { public, private }

class EventModel {
  final String? id;
  final String title;
  final String description;
  final String category;
  final String venue;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime checkInOpenAt;
  final DateTime checkInCloseAt;
  final int capacity;
  final int registeredCount;
  final int points;
  final bool isPaid;
  final double fee;
  final String? posterBase64;
  final String? bankQrBase64;
  final EventStatus status;
  final EventVisibility visibility;
  final String? inviteCode;
  final String? createdBy;
  final DateTime? createdAt;

  const EventModel({
    this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.venue,
    required this.startAt,
    required this.endAt,
    required this.checkInOpenAt,
    required this.checkInCloseAt,
    required this.capacity,
    required this.registeredCount,
    required this.points,
    required this.isPaid,
    required this.fee,
    required this.posterBase64,
    required this.bankQrBase64,
    required this.status,
    this.visibility = EventVisibility.public,
    this.inviteCode,
    this.createdBy,
    this.createdAt,
  });

  bool get isDraft => status == EventStatus.draft;

  bool get isPrivate => visibility == EventVisibility.private;

  bool get isFull => capacity > 0 && registeredCount >= capacity;

  /// Upcoming = esok dan seterusnya, Today = hari ni, Completed = sebelum hari ni.
  EventPhase get phase {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    if (startAt.isBefore(today)) return EventPhase.completed;
    if (startAt.isBefore(tomorrow)) return EventPhase.today;
    return EventPhase.upcoming;
  }

  factory EventModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};

    DateTime readTime(String key, DateTime fallback) {
      final value = d[key];
      return value is Timestamp ? value.toDate() : fallback;
    }

    final start = readTime('startAt', DateTime.now());
    final end = readTime('endAt', start);

    return EventModel(
      id: doc.id,
      title: (d['title'] as String?) ?? '',
      description: (d['description'] as String?) ?? '',
      category: (d['category'] as String?) ?? '',
      venue: (d['venue'] as String?) ?? '',
      startAt: start,
      endAt: end,
      checkInOpenAt: readTime('checkInOpenAt', start),
      checkInCloseAt: readTime('checkInCloseAt', end),
      capacity: (d['capacity'] as num?)?.toInt() ?? 0,
      registeredCount: (d['registeredCount'] as num?)?.toInt() ?? 0,
      points: (d['points'] as num?)?.toInt() ?? 0,
      isPaid: (d['isPaid'] as bool?) ?? false,
      fee: (d['fee'] as num?)?.toDouble() ?? 0,
      posterBase64: d['posterBase64'] as String?,
      bankQrBase64: d['bankQrBase64'] as String?,
      status: d['status'] == 'published'
          ? EventStatus.published
          : EventStatus.draft,
      visibility: d['visibility'] == 'private'
          ? EventVisibility.private
          : EventVisibility.public,
      inviteCode: d['inviteCode'] as String?,
      createdBy: d['createdBy'] as String?,
      createdAt: d['createdAt'] is Timestamp
          ? (d['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'titleLower': title.toLowerCase(),
        'description': description,
        'category': category,
        'venue': venue,
        'startAt': Timestamp.fromDate(startAt),
        'endAt': Timestamp.fromDate(endAt),
        'checkInOpenAt': Timestamp.fromDate(checkInOpenAt),
        'checkInCloseAt': Timestamp.fromDate(checkInCloseAt),
        'capacity': capacity,
        'registeredCount': registeredCount,
        'points': points,
        'isPaid': isPaid,
        'fee': fee,
        'posterBase64': posterBase64,
        'bankQrBase64': bankQrBase64,
        'status': status.name,
        'visibility': visibility.name,
      };
}
