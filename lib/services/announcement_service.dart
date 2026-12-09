import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/announcement_model.dart';
import 'event_service.dart';

/// Announcement disimpan berasingan dari event dalam collection
/// `announcements`, kerana ia tiada pendaftaran, slot, bayaran atau points.
class AnnouncementService {
  AnnouncementService._();
  static final AnnouncementService instance = AnnouncementService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('announcements');

  /// Admin: semua announcement termasuk draf.
  Stream<List<AnnouncementModel>> watchAll() => _col.snapshots().map(
        (s) => s.docs.map(AnnouncementModel.fromDoc).toList()
      ..sort(AnnouncementModel.compare),
  );

  /// Student: hanya yang published dan belum tamat tempoh.
  /// Penapis status wajib ada dalam query kerana Firestore rules memerlukannya.
  Stream<List<AnnouncementModel>> watchPublished() => _col
      .where('status', isEqualTo: 'published')
      .snapshots()
      .map((s) => s.docs
      .map(AnnouncementModel.fromDoc)
      .where((a) => !a.isExpired)
      .toList()
    ..sort(AnnouncementModel.compare));

  Stream<AnnouncementModel?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? AnnouncementModel.fromDoc(d) : null);

  /// Cipta atau kemas kini. Pulangkan ID.
  Future<String> save(
      AnnouncementModel a, {
        required bool publish,
        bool wasPublished = false,
      }) async {
    final isNew = a.id == null;
    // Medan pilihan yang kosong: dibuang masa edit, diabaikan masa cipta
    Object? optional(Object? value) =>
        value ?? (isNew ? null : FieldValue.delete());
    String? clean(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();

    final data = <String, dynamic>{
      'title': a.title.trim(),
      'description': a.description.trim(),
      'posterBase64': optional(a.posterBase64),
      'startAt':
      optional(a.startAt == null ? null : Timestamp.fromDate(a.startAt!)),
      'endAt': optional(a.endAt == null ? null : Timestamp.fromDate(a.endAt!)),
      'venue': optional(clean(a.venue)),
      'link': optional(clean(a.link)),
      'status': publish ? 'published' : 'draft',
      'pinned': a.pinned,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': FirebaseAuth.instance.currentUser?.uid,
      // Masa publish pertama, supaya student nampak sebagai "baru"
      if (publish && !wasPublished) 'publishedAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    }..removeWhere((_, v) => v == null);

    try {
      if (isNew) {
        final ref = await _col.add(data);
        return ref.id;
      }
      await _col.doc(a.id).set(data, SetOptions(merge: true));
      return a.id!;
    } on FirebaseException catch (e) {
      throw EventException('Could not save the announcement (${e.code}).');
    }
  }

  Future<void> setPinned(String id, bool pinned) async {
    try {
      await _col.doc(id).update({'pinned': pinned});
    } on FirebaseException catch (e) {
      throw EventException('Could not update the announcement (${e.code}).');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _col.doc(id).delete();
    } on FirebaseException catch (e) {
      throw EventException('Could not delete the announcement (${e.code}).');
    }
  }
}