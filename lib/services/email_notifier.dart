import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/app_config.dart';

/// Minta Google Apps Script hantar email kepada student.
///
/// App hanya hantar ID. Apps Script sendiri baca Firestore dan tentukan isi
/// email ikut data sebenar, jadi URL ni tak boleh disalahgunakan untuk
/// menghantar email palsu. Email yang sama juga tak dihantar dua kali.
class EmailNotifier {
  EmailNotifier._();

  /// Bayaran diluluskan atau ditolak.
  static Future<void> paymentStatusChanged(String registrationId) =>
      _post({'kind': 'payment', 'registrationId': registrationId});

  /// Check-in atau pendaftaran dibatalkan oleh admin.
  static Future<void> revocation(String registrationId) =>
      _post({'kind': 'revoke', 'registrationId': registrationId});

  /// Akaun digantung atau gantungan ditarik balik.
  static Future<void> accountStatus(String uid) =>
      _post({'kind': 'account', 'uid': uid});

  static Future<void> _post(Map<String, String> body) async {
    const url = AppConfig.emailWebhookUrl;
    if (url.isEmpty) return;
    try {
      // Apps Script balas dengan redirect lepas siap jalan. Email dah dihantar
      // walaupun redirect tu tak diikut, jadi kita tak perlu semak respons.
      await http
          .post(
        Uri.parse(url),
        headers: {'Content-Type': 'text/plain'},
        body: jsonEncode(body),
      )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      // Email gagal tak patut halang admin. Status dalam app tetap berubah.
      debugPrint('[MyChamp] Email notify failed: $e');
    }
  }
}