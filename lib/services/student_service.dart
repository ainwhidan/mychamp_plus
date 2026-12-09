import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/event_model.dart';
import '../models/registration_model.dart';
import 'event_service.dart';

class StudentProfile {
  final String uid;
  final String name;
  final String email;
  final int points;
  final String? photoUrl;

  const StudentProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.points,
    this.photoUrl,
  });

  /// d20231106418@siswa.upsi.edu.my jadi D20231106418
  String get matricNo => email.split('@').first.toUpperCase();
}

class StudentService {
  StudentService._();
  static final StudentService instance = StudentService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _registrations =>
      _db.collection('registrations');

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw const EventException('Please log in again.');
    return uid;
  }

  String _regId(String eventId) => '${eventId}_$_uid';

  CollectionReference<Map<String, dynamic>> get _saved =>
      _db.collection('users').doc(_uid).collection('saved');

  // ---------- Profile ----------

  Stream<StudentProfile> watchProfile() {
    final user = FirebaseAuth.instance.currentUser;
    return _db.collection('users').doc(_uid).snapshots().map((doc) {
      final d = doc.data() ?? <String, dynamic>{};
      final email = (d['email'] as String?) ?? user?.email ?? '';
      final name = (d['name'] as String?)?.trim();
      return StudentProfile(
        uid: doc.id,
        name: (name == null || name.isEmpty) ? email.split('@').first : name,
        email: email,
        points: (d['points'] as num?)?.toInt() ?? 0,
        photoUrl: (d['photoUrl'] as String?) ?? user?.photoURL,
      );
    });
  }

  // ---------- Saved ----------

  Stream<Set<String>> watchSavedIds() =>
      _saved.snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  Future<void> setSaved(String eventId, bool saved) async {
    try {
      if (saved) {
        await _saved.doc(eventId).set({'savedAt': FieldValue.serverTimestamp()});
      } else {
        await _saved.doc(eventId).delete();
      }
    } on FirebaseException {
      throw const EventException('Could not update saved events.');
    }
  }

  /// Senarai event yang disimpan. Event yang dah dipadam atau jadi draft diabaikan.
  Stream<List<EventModel>> watchSavedEvents() =>
      watchSavedIds().asyncMap((ids) async {
        final events = await Future.wait(ids.map(EventService.instance.getOne));
        final list = events.whereType<EventModel>().toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
        return list;
      });

  // ---------- Registration ----------

  Stream<RegistrationModel?> watchRegistration(String eventId) =>
      _registrations.doc(_regId(eventId)).snapshots().map(
            (doc) => doc.exists ? RegistrationModel.fromDoc(doc) : null,
      );

  Stream<List<RegistrationModel>> watchMyRegistrations() => _registrations
      .where('uid', isEqualTo: _uid)
      .snapshots()
      .map((snap) {
    final list = snap.docs.map(RegistrationModel.fromDoc).toList()
      ..sort((a, b) => b.eventStartAt.compareTo(a.eventStartAt));
    return list;
  });

  /// Register guna transaction supaya dua student yang tekan serentak
  /// tak boleh lepas participant limit.
  Future<RegistrationStatus> register({
    required String eventId,
    required StudentProfile profile,
    String? receiptBase64,
  }) async {
    final eventRef = _db.collection('events').doc(eventId);
    final regRef = _registrations.doc(_regId(eventId));

    try {
      return await _db.runTransaction<RegistrationStatus>((tx) async {
        final eventSnap = await tx.get(eventRef);
        final regSnap = await tx.get(regRef);
        final userSnap = await tx.get(_db.collection('users').doc(profile.uid));

        if ((userSnap.data()?['suspended'] as bool?) ?? false) {
          throw const EventException(
            'Your account is suspended, so you cannot register for events. '
                'Please contact the organiser.',
          );
        }
        if (!eventSnap.exists) {
          throw const EventException('This event is no longer available.');
        }
        if (regSnap.exists &&
            RegistrationModel.fromDoc(regSnap).status ==
                RegistrationStatus.revoked) {
          throw const EventException(
            'Your registration for this event was revoked by the organiser.',
          );
        }
        // Boleh daftar semula hanya kalau pendaftaran lama ditolak admin
        if (regSnap.exists &&
            RegistrationModel.fromDoc(regSnap).status !=
                RegistrationStatus.rejected) {
          throw const EventException('You have already registered.');
        }

        final event = EventModel.fromDoc(eventSnap);
        if (event.isDraft) {
          throw const EventException('This event is not open yet.');
        }
        if (!event.startAt.isAfter(DateTime.now())) {
          throw const EventException('Registration for this event is closed.');
        }
        if (event.isFull) {
          throw const EventException('Sorry, this event is already full.');
        }
        if (event.isPaid && (receiptBase64 == null || receiptBase64.isEmpty)) {
          throw const EventException('Please upload your payment receipt.');
        }

        final status = event.isPaid
            ? RegistrationStatus.pending
            : RegistrationStatus.registered;

        tx.set(regRef, {
          'eventId': eventId,
          'uid': profile.uid,
          'studentName': profile.name,
          'studentEmail': profile.email,
          'matricNo': profile.matricNo,
          'status': status.name,
          'isPaid': event.isPaid,
          'fee': event.fee,
          'receiptBase64': event.isPaid ? receiptBase64 : null,
          'eventTitle': event.title,
          'eventVenue': event.venue,
          'eventStartAt': Timestamp.fromDate(event.startAt),
          'eventPoints': event.points,
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(eventRef, {'registeredCount': event.registeredCount + 1});
        return status;
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const EventException(
          'Registration failed. The event may be full or closed.',
        );
      }
      throw EventException('Registration failed (${e.code}).');
    }
  }
}