import 'package:shared_preferences/shared_preferences.dart';

/// Akaun Google student terakhir yang berjaya log masuk, untuk butang
/// "Continue as" selepas Logout.
///
/// Hanya nama, email dan URL gambar disimpan dalam phone. Tiada password atau
/// token disimpan, jadi Google tetap mengesahkan setiap kali log masuk.
class SavedAccount {
  final String name;
  final String email;
  final String? photoUrl;

  const SavedAccount({required this.name, required this.email, this.photoUrl});

  /// Nama pertama sahaja untuk label butang, contohnya "NURUL".
  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? email : parts.first;
  }
}

class LastAccountStore {
  LastAccountStore._();

  static const _kName = 'last_account_name';
  static const _kEmail = 'last_account_email';
  static const _kPhoto = 'last_account_photo';

  static Future<SavedAccount?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_kEmail);
      if (email == null || email.isEmpty) return null;
      return SavedAccount(
        name: prefs.getString(_kName) ?? email,
        email: email,
        photoUrl: prefs.getString(_kPhoto),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(SavedAccount account) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kName, account.name);
      await prefs.setString(_kEmail, account.email);
      if (account.photoUrl == null) {
        await prefs.remove(_kPhoto);
      } else {
        await prefs.setString(_kPhoto, account.photoUrl!);
      }
    } catch (_) {
      // Tak kritikal. Login tetap berjaya walaupun gagal disimpan.
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kName);
      await prefs.remove(_kEmail);
      await prefs.remove(_kPhoto);
    } catch (_) {}
  }
}