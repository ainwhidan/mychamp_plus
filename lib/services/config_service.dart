import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_config.dart';
import 'event_service.dart';

/// Tetapan sistem yang admin boleh ubah tanpa ubah kod.
/// Disimpan dalam satu dokumen: config/app
class SystemSettings {
  /// Sasaran MyChamp points satu semester.
  final int mychampTarget;

  const SystemSettings({this.mychampTarget = AppConfig.mychampTarget});

  factory SystemSettings.fromMap(Map<String, dynamic>? d) => SystemSettings(
    mychampTarget:
    (d?['mychampTarget'] as num?)?.toInt() ?? AppConfig.mychampTarget,
  );
}

class ConfigService {
  ConfigService._();
  static final ConfigService instance = ConfigService._();

  final DocumentReference<Map<String, dynamic>> _doc =
  FirebaseFirestore.instance.collection('config').doc('app');

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  /// Nilai terkini dalam memori, untuk kod yang perlukan nilai serta merta
  /// (contohnya filter Manage Students).
  SystemSettings current = const SystemSettings();

  /// Mula dengar perubahan. Dipanggil dari dashboard admin.
  void startListening() {
    if (_sub != null) return;
    _sub = _doc.snapshots().listen(
          (snap) => current = SystemSettings.fromMap(snap.data()),
      onError: (_) {},
    );
  }

  Future<void> stopListening() async {
    await _sub?.cancel();
    _sub = null;
  }

  Stream<SystemSettings> watch() =>
      _doc.snapshots().map((s) => SystemSettings.fromMap(s.data()));

  /// Admin sahaja (dikuatkuasa dalam Firestore rules).
  Future<void> saveTarget(int mychampTarget) async {
    if (mychampTarget < 1 || mychampTarget > 1000) {
      throw const EventException('MyChamp target must be between 1 and 1000.');
    }
    try {
      await _doc.set({
        'mychampTarget': mychampTarget,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': FirebaseAuth.instance.currentUser?.uid,
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw EventException('Could not save settings (${e.code}).');
    }
  }
}