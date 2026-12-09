import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'event_service.dart';

class AdminProfile {
  final String uid;
  final String name;
  final String email;
  final String? photoBase64;

  const AdminProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.photoBase64,
  });

  /// 900101015555@admin.mychamp-plus.app jadi 900101015555
  String get adminId => email.split('@').first.toUpperCase();

  String get displayName => name.trim().isEmpty ? 'Admin' : name.trim();

  String get initial => displayName.substring(0, 1).toUpperCase();
}

/// Profil admin: nama, gambar dan tukar password.
class AdminProfileService {
  AdminProfileService._();
  static final AdminProfileService instance = AdminProfileService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('users').doc(_user?.uid ?? '_');

  Stream<AdminProfile> watchMe() => _doc.snapshots().map((s) {
    final d = s.data() ?? <String, dynamic>{};
    final photo = d['photoBase64'] as String?;
    return AdminProfile(
      uid: s.id,
      name: (d['name'] as String?) ?? '',
      email: (d['email'] as String?) ?? _user?.email ?? '',
      photoBase64: (photo == null || photo.isEmpty) ? null : photo,
    );
  });

  Future<void> updateName(String name) async {
    final clean = name.trim();
    if (clean.length < 2) {
      throw const EventException('Please enter your name.');
    }
    if (clean.length > 60) {
      throw const EventException('Name is too long (max 60 characters).');
    }
    await _write({'name': clean}, 'update your name');
  }

  /// null untuk buang gambar.
  Future<void> updatePhoto(String? base64) => _write(
    {'photoBase64': base64 ?? FieldValue.delete()},
    'update your photo',
  );

  Future<void> _write(Map<String, dynamic> data, String action) async {
    try {
      await _doc.set(data, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw EventException('Could not $action (${e.code}).');
    }
  }

  /// Tukar password. Firebase wajibkan log masuk semula dengan password lama
  /// dulu, supaya orang lain yang pegang phone admin tak boleh tukar password.
  Future<void> changePassword({
    required String current,
    required String newPassword,
    required String confirm,
  }) async {
    final user = _user;
    final email = user?.email;
    if (user == null || email == null) {
      throw const EventException('Please sign in again.');
    }
    if (current.isEmpty) {
      throw const EventException('Please enter your current password.');
    }
    if (newPassword.length < 8) {
      throw const EventException(
        'New password must be at least 8 characters.',
      );
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(newPassword) ||
        !RegExp(r'[0-9]').hasMatch(newPassword)) {
      throw const EventException(
        'New password must contain both letters and numbers.',
      );
    }
    if (newPassword != confirm) {
      throw const EventException('New passwords do not match.');
    }
    if (newPassword == current) {
      throw const EventException(
        'New password must be different from the current one.',
      );
    }

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: current),
      );
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw EventException(switch (e.code) {
        'wrong-password' ||
        'invalid-credential' ||
        'INVALID_LOGIN_CREDENTIALS' =>
        'Current password is incorrect.',
        'too-many-requests' =>
        'Too many attempts. Please wait a few minutes and try again.',
        'weak-password' => 'New password is too weak.',
        'network-request-failed' => 'No internet connection.',
        _ => 'Could not change password (${e.code}).',
      });
    }
  }
}