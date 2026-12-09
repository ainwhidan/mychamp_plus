import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/semester.dart';
import 'event_service.dart';

/// Urus semester Degree dan Diploma. Admin tekan "Start New Semester" bila
/// semester lama tamat, dan semua event serta points selepas itu masuk ke
/// semester baru.
class SemesterService {
  SemesterService._();
  static final SemesterService instance = SemesterService._();

  final CollectionReference<Map<String, dynamic>> _col =
  FirebaseFirestore.instance.collection('semesters');

  Stream<List<SemesterRecord>> watchAll() => _col
      .snapshots()
      .map((s) => s.docs.map(SemesterRecord.fromDoc).toList());

  Future<List<SemesterRecord>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map(SemesterRecord.fromDoc).toList();
  }

  /// Admin sahaja. Mula semester baru untuk satu tahap, bermula sekarang.
  Future<void> startNew({
    required StudyLevel level,
    required int number,
    required int startYear,
  }) async {
    try {
      final timeline = SemesterTimeline(level, await fetchAll());
      final current = timeline.current;
      if (current.number == number && current.startYear == startYear) {
        throw EventException(
          '${current.label} is already the current ${level.label} semester.',
        );
      }
      final older = startYear < current.startYear ||
          (startYear == current.startYear && number < current.number);
      if (older) {
        throw EventException(
          'Choose a semester after ${current.label}.',
        );
      }
      await _col.add({
        'level': level.key,
        'number': number,
        'startYear': startYear,
        'startAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
      });
    } on FirebaseException catch (e) {
      throw EventException('Could not start the semester (${e.code}).');
    }
  }

  /// Admin sahaja. Batal semester terbaru satu tahap, dalam masa 24 jam.
  Future<void> undoLatest(StudyLevel level) async {
    try {
      final latest = SemesterTimeline(level, await fetchAll()).latest;
      if (latest == null) {
        throw const EventException('There is no semester to undo.');
      }
      if (!latest.canUndo) {
        throw const EventException(
          'A semester can only be undone within 24 hours of starting it.',
        );
      }
      await _col.doc(latest.id).delete();
    } on FirebaseException catch (e) {
      throw EventException('Could not undo the semester (${e.code}).');
    }
  }
}