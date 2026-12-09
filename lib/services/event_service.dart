import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../core/formatters.dart';
import '../models/event_model.dart';

class EventException implements Exception {
  final String message;
  const EventException(this.message);

  @override
  String toString() => message;
}

class EventService {
  EventService._();
  static final EventService instance = EventService._();

  /// Had saiz setiap gambar. Dua gambar mesti muat dalam had 1 MB satu doc Firestore.
  static const int maxImageBytes = 300 * 1024;

  // Tiada huruf yang mengelirukan macam O/0 dan I/1
  static const String _codeChars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');

  /// eventCodes/{CODE} = { eventId }. Student boleh get satu code,
  /// tapi tak boleh list semua code, jadi event private tak boleh dicari.
  CollectionReference<Map<String, dynamic>> get _codes =>
      _db.collection('eventCodes');

  Stream<List<EventModel>> watchAll() => _events
      .orderBy('startAt')
      .snapshots()
      .map((snap) => snap.docs.map(EventModel.fromDoc).toList());

  /// Untuk student: hanya event published dan public, disusun ikut tarikh.
  /// Dua penapis equality ni wajib sebab rules Firestore semak benda yang sama.
  Stream<List<EventModel>> watchPublicEvents() => _events
      .where('status', isEqualTo: 'published')
      .where('visibility', isEqualTo: 'public')
      .snapshots()
      .map((snap) {
        final list = snap.docs.map(EventModel.fromDoc).toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
        return list;
      });

  Future<EventModel?> getOne(String id) async {
    try {
      final doc = await _events.doc(id).get();
      return doc.exists ? EventModel.fromDoc(doc) : null;
    } on FirebaseException {
      return null;
    }
  }

  Stream<EventModel?> watchOne(String id) => _events
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? EventModel.fromDoc(doc) : null);

  /// Create kalau event.id null, update kalau dah ada id. Return id event.
  Future<String> save(EventModel event) async {
    try {
      final ref = event.id == null ? _events.doc() : _events.doc(event.id);
      final data = event.toMap()..['updatedAt'] = FieldValue.serverTimestamp();
      final batch = _db.batch();

      if (event.isPrivate) {
        final code = event.inviteCode ?? await _generateUniqueCode();
        data['inviteCode'] = code;
        batch.set(_codes.doc(code), {'eventId': ref.id});
      } else {
        data['inviteCode'] = null;
        // Event ditukar dari private ke public: matikan code lama
        if (event.inviteCode != null) batch.delete(_codes.doc(event.inviteCode));
      }

      if (event.id == null) {
        data['createdAt'] = FieldValue.serverTimestamp();
        data['createdBy'] = FirebaseAuth.instance.currentUser?.uid;
        data['registeredCount'] = 0;
        batch.set(ref, data);
      } else {
        // Jangan overwrite jumlah peserta yang dah register
        data.remove('registeredCount');
        batch.update(ref, data);
      }

      await batch.commit();
      return ref.id;
    } on FirebaseException catch (e) {
      throw EventException(_friendly(e));
    }
  }

  Future<void> delete(EventModel event) async {
    try {
      final batch = _db.batch()..delete(_events.doc(event.id));
      if (event.inviteCode != null) batch.delete(_codes.doc(event.inviteCode));
      await batch.commit();
    } on FirebaseException catch (e) {
      throw EventException(_friendly(e));
    }
  }

  /// Untuk student nanti: cari event private guna invite code.
  /// Return null kalau code salah atau event belum published.
  Future<EventModel?> findByInviteCode(String input) async {
    final code = input.trim().toUpperCase();
    if (code.isEmpty) return null;
    try {
      final codeDoc = await _codes.doc(code).get();
      final eventId = codeDoc.data()?['eventId'] as String?;
      if (eventId == null) return null;
      final eventDoc = await _events.doc(eventId).get();
      return eventDoc.exists ? EventModel.fromDoc(eventDoc) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      throw EventException(_friendly(e));
    }
  }

  /// Mesej yang admin copy dan hantar ke group WhatsApp kelas.
  String inviteMessage(EventModel e) =>
      "You're invited to a private event on MyChamp+.\n\n"
      '${e.title}\n'
      '${Fmt.dateShort(e.startAt)}, ${Fmt.time(e.startAt)} - ${Fmt.time(e.endAt)}\n'
      '${e.venue}\n\n'
      'Invite code: ${e.inviteCode}\n'
      'Open MyChamp+, tap Join with Code, and enter the code above.';

  Future<String> _generateUniqueCode() async {
    final random = Random.secure();
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = List.generate(
        6,
        (_) => _codeChars[random.nextInt(_codeChars.length)],
      ).join();
      final existing = await _codes.doc(code).get();
      if (!existing.exists) return code;
    }
    throw const EventException('Could not create an invite code. Try again.');
  }

  /// Pilih gambar dari gallery, compress, dan return sebagai base64.
  Future<String?> pickImageBase64({
    required double maxWidth,
    required int quality,
  }) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxWidth,
      imageQuality: quality,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > maxImageBytes) {
      throw const EventException(
        'Image is too large. Please choose a smaller image.',
      );
    }
    return base64Encode(bytes);
  }

  String _friendly(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to do this.';
      case 'unavailable':
        return 'No internet connection.';
      case 'invalid-argument':
        return 'Event data is too large. Try smaller images.';
      default:
        return 'Something went wrong (${e.code}).';
    }
  }
}
