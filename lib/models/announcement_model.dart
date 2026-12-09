import 'package:cloud_firestore/cloud_firestore.dart';

/// Announcement: maklumat untuk semua student, tanpa pendaftaran,
/// tanpa check-in dan tanpa MyChamp points.
class AnnouncementModel {
  final String? id;
  final String title;
  final String description;
  final String? posterBase64;

  /// Pilihan. Untuk announcement event terbuka yang ada tarikh.
  final DateTime? startAt;
  final DateTime? endAt;
  final String? venue;

  /// Pilihan. Contohnya live stream, borang atau laman rasmi.
  final String? link;

  final bool isPublished;
  final bool pinned;
  final DateTime? createdAt;
  final DateTime? publishedAt;

  /// Announcement tanpa tarikh kekal dipaparkan selama ni.
  static const Duration noDateLifetime = Duration(days: 30);

  const AnnouncementModel({
    this.id,
    required this.title,
    required this.description,
    this.posterBase64,
    this.startAt,
    this.endAt,
    this.venue,
    this.link,
    this.isPublished = false,
    this.pinned = false,
    this.createdAt,
    this.publishedAt,
  });

  bool get hasSchedule => startAt != null;

  /// Selepas masa ni, announcement disembunyikan dari student.
  DateTime get showUntil {
    if (startAt != null) return endAt ?? startAt!.add(const Duration(hours: 1));
    final base = publishedAt ?? createdAt ?? DateTime.now();
    return base.add(noDateLifetime);
  }

  bool get isExpired => DateTime.now().isAfter(showUntil);

  /// Untuk paparan student: pin dulu, kemudian yang terbaru.
  static int compare(AnnouncementModel a, AnnouncementModel b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    final ta = a.publishedAt ?? a.createdAt ?? DateTime(2000);
    final tb = b.publishedAt ?? b.createdAt ?? DateTime(2000);
    return tb.compareTo(ta);
  }

  static DateTime? _date(dynamic v) => v is Timestamp ? v.toDate() : null;

  factory AnnouncementModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    String? text(String key) {
      final v = d[key] as String?;
      return (v == null || v.trim().isEmpty) ? null : v;
    }

    return AnnouncementModel(
      id: doc.id,
      title: (d['title'] as String?) ?? '',
      description: (d['description'] as String?) ?? '',
      posterBase64: text('posterBase64'),
      startAt: _date(d['startAt']),
      endAt: _date(d['endAt']),
      venue: text('venue'),
      link: text('link'),
      isPublished: d['status'] == 'published',
      pinned: (d['pinned'] as bool?) ?? false,
      createdAt: _date(d['createdAt']),
      publishedAt: _date(d['publishedAt']),
    );
  }
}