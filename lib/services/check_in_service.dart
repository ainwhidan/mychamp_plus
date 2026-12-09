import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/event_model.dart';
import '../models/registration_model.dart';
import 'event_service.dart';

/// Token rahsia untuk QR check-in.
///
/// Token disimpan dalam checkInTokens/{eventId}, yang hanya admin boleh baca.
/// Jadi student tak boleh check in tanpa scan QR sebenar, walaupun dia boleh
/// baca maklumat event.
class CheckInService {
  CheckInService._();
  static final CheckInService instance = CheckInService._();

  static const String _prefix = 'MYCHAMP';
  static const String _chars =
      'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _ref(String eventId) =>
      _db.collection('checkInTokens').doc(eventId);

  /// Isi QR: MYCHAMP|v1|eventId|token
  static String payload(String eventId, String token) =>
      '$_prefix|v1|$eventId|$token';

  /// Untuk student nanti: pecahkan isi QR. Null kalau bukan QR MyChamp+.
  static ({String eventId, String token})? parse(String raw) {
    final parts = raw.trim().split('|');
    if (parts.length != 4 || parts[0] != _prefix || parts[1] != 'v1') {
      return null;
    }
    return (eventId: parts[2], token: parts[3]);
  }

  Future<String> getOrCreateToken(String eventId) async {
    try {
      final snap = await _ref(eventId).get();
      final existing = snap.data()?['token'] as String?;
      if (existing != null && existing.isNotEmpty) return existing;
      return await regenerate(eventId);
    } on FirebaseException catch (e) {
      throw EventException('Could not load the QR code (${e.code}).');
    }
  }

  /// Buat token baru. QR lama terus tak boleh digunakan.
  Future<String> regenerate(String eventId) async {
    final random = Random.secure();
    final token =
    List.generate(24, (_) => _chars[random.nextInt(_chars.length)]).join();
    try {
      await _ref(eventId).set({
        'token': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return token;
    } on FirebaseException catch (e) {
      throw EventException('Could not create a QR code (${e.code}).');
    }
  }

  // ================= STUDENT =================

  /// Student scan QR: tandakan hadir dan tambah points dalam satu transaction.
  /// Firestore rules semak token, masa check-in dan nilai points.
  Future<({DateTime time, int points})> checkIn({
    required String rawQr,
    required String expectedEventId,
  }) async {
    final parsed = parse(rawQr);
    if (parsed == null) {
      throw const EventException('This is not a MyChamp+ check-in QR code.');
    }
    if (parsed.eventId != expectedEventId) {
      throw const EventException('This QR code is for a different event.');
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw const EventException('Please log in again.');

    final eventRef = _db.collection('events').doc(parsed.eventId);
    final regRef =
    _db.collection('registrations').doc('${parsed.eventId}_$uid');
    final userRef = _db.collection('users').doc(uid);

    try {
      return await _db.runTransaction((tx) async {
        final eventSnap = await tx.get(eventRef);
        final regSnap = await tx.get(regRef);
        final userSnap = await tx.get(userRef);

        if (!eventSnap.exists) {
          throw const EventException('This event is no longer available.');
        }
        if (!regSnap.exists) {
          throw const EventException('You are not registered for this event.');
        }

        final event = EventModel.fromDoc(eventSnap);
        final reg = RegistrationModel.fromDoc(regSnap);
        final now = DateTime.now();

        if (reg.isCheckedIn) {
          throw const EventException('You have already checked in.');
        }
        if (reg.status == RegistrationStatus.pending) {
          throw const EventException('Your payment has not been approved yet.');
        }
        if (reg.status == RegistrationStatus.rejected) {
          throw const EventException('Your registration was rejected.');
        }
        if (reg.status == RegistrationStatus.revoked) {
          throw const EventException(
            'Your registration was revoked by the organiser.',
          );
        }
        if (reg.checkInRevoked) {
          throw const EventException(
            'Your check-in for this event was revoked by the organiser.',
          );
        }
        if (now.isBefore(event.checkInOpenAt)) {
          throw EventException(
            'Check-in opens at ${_time(event.checkInOpenAt)}.',
          );
        }
        if (now.isAfter(event.checkInCloseAt)) {
          throw const EventException('Check-in for this event has closed.');
        }

        final current = (userSnap.data()?['points'] as num?)?.toInt() ?? 0;
        final attended =
            (userSnap.data()?['eventsAttended'] as num?)?.toInt() ?? 0;

        tx.update(regRef, {
          'checkedInAt': FieldValue.serverTimestamp(),
          'pointsAwarded': event.points,
          'checkInToken': parsed.token,
        });
        tx.update(userRef, {
          'points': current + event.points,
          'eventsAttended': attended + 1,
          'lastCheckInEvent': event.id,
        });
        return (time: now, points: event.points);
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const EventException(
          'This QR code is not valid or check-in is closed. '
              'Please scan the QR shown by the organiser.',
        );
      }
      throw EventException('Check-in failed (${e.code}).');
    }
  }

  static String _time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }
}