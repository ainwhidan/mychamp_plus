import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'last_account_store.dart';

enum UserRole { student, admin }

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();
  static const String adminDomain = '@admin.mychamp-plus.app';
  static const String studentDomain = '@siswa.upsi.edu.my';

  /// Web client ID dari Firebase Console (Authentication > Google > Web SDK configuration).
  /// Wajib untuk Android, dan dipakai juga di iOS.
  static const String _webClientId =
      '273548142854-5060q7ttv4n52qmpf7oa8ati9urfrok3.apps.googleusercontent.com';

  /// Tukar ID admin kepada email Firebase. Kalau dah ada @, guna terus.
  static String adminEmailFromId(String input) {
    final value = input.trim().toLowerCase();
    return value.contains('@') ? value : '$value$adminDomain';
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _google = GoogleSignIn.instance;
  Future<void>? _googleInit;

  /// GoogleSignIn.initialize hanya boleh dipanggil sekali.
  Future<void> _ensureGoogleInit() {
    return _googleInit ??= _google.initialize(
      serverClientId: _webClientId,
      hostedDomain: 'siswa.upsi.edu.my',
    );
  }

  User? get currentUser => _auth.currentUser;

  /// Role user yang tengah login. Null kalau belum login atau doc tak wujud.
  Future<UserRole?> currentRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final snap = await _db.collection('users').doc(user.uid).get();
      if (!snap.exists) return null;
      return _parseRole(snap.data()?['role']);
    } catch (_) {
      return null;
    }
  }

  Future<UserRole> signInWithEmail({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await _verifyRole(cred.user!, role);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendly(e));
    } on FirebaseException catch (e) {
      await _auth.signOut();
      throw AuthException('Database error (${e.code}). Please try again.');
    }
  }

  /// Return null kalau user cancel picker Google.
  ///
  /// [loginHint]: email akaun yang disimpan untuk "Continue as". Cuba login
  /// senyap guna sesi Google terakhir. Kalau tak dapat atau email lain,
  /// buka picker biasa.
  Future<UserRole?> signInWithGoogle(UserRole role, {String? loginHint}) async {
    try {
      await _ensureGoogleInit();

      GoogleSignInAccount? account;

      if (loginHint != null) {
        // "Continue as": cuba guna sesi Google sedia ada tanpa picker
        try {
          final restored = await _google.attemptLightweightAuthentication();
          if (restored != null &&
              restored.email.toLowerCase() == loginHint.toLowerCase()) {
            account = restored;
          }
        } catch (_) {
          // Abaikan, fallback ke picker di bawah
        }
      } else {
        // "Login with Google": paksa picker supaya boleh pilih akaun lain
        try {
          await _google.signOut();
        } catch (_) {}
      }

      account ??= await _google.authenticate();

      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException('Google sign in failed. Please try again.');
      }

      final cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );

      // Nama dan gambar terus dari akaun Google
      final profileName = account.displayName?.trim();
      final profilePhoto = account.photoUrl;

      final verified = await _verifyRole(
        cred.user!,
        role,
        profileName: profileName,
        profilePhoto: profilePhoto,
      );

      // Simpan untuk butang "Continue as" pada log masuk seterusnya
      final user = cred.user!;
      if (verified == UserRole.student && user.email != null) {
        await LastAccountStore.save(
          SavedAccount(
            name: (profileName != null && profileName.isNotEmpty)
                ? profileName
                : (_googleName(user) ?? user.email!),
            email: user.email!.toLowerCase(),
            photoUrl: profilePhoto ?? user.photoURL,
          ),
        );
      }
      return verified;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw AuthException('Google sign in failed (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendly(e));
    } on FirebaseException catch (e) {
      await _auth.signOut();
      throw AuthException('Database error (${e.code}). Please try again.');
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_friendly(e));
    }
  }

  /// Logout Firebase sahaja. Sesi Google dikekalkan untuk "Continue as".
  Future<void> signOut() => _auth.signOut();

  /// Dipanggil bila student tekan Remove pada kad "Continue as".
  Future<void> forgetGoogleAccount() async {
    try {
      await _ensureGoogleInit();
      await _google.signOut();
    } catch (_) {}
  }

  // Pastikan role dalam Firestore sama dengan butang yang user tekan.
  Future<UserRole> _verifyRole(
      User user,
      UserRole selected, {
        String? profileName,
        String? profilePhoto,
      }) async {
    final email = (user.email ?? '').toLowerCase();
    final googleName = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : _googleName(user);
    final photoUrl = profilePhoto ?? user.photoURL;
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();

    if (!snap.exists) {
      // Pelajar baru dengan siswa email: auto create profile.
      if (selected == UserRole.student && email.endsWith(studentDomain)) {
        await ref.set({
          'uid': user.uid,
          'email': email,
          'name': (googleName == null || googleName.isEmpty)
              ? email.split('@').first
              : googleName,
          'photoUrl': photoUrl,
          'role': 'student',
          'points': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return UserRole.student;
      }
      await _auth.signOut();
      throw AuthException(
        selected == UserRole.student
            ? 'Please use your siswa email ($studentDomain).'
            : 'This account is not registered as admin.',
      );
    }

    final actual = _parseRole(snap.data()?['role']);
    if (actual != selected) {
      await _auth.signOut();
      throw AuthException(
        selected == UserRole.student
            ? 'This is an admin account. Please use Login as Admin.'
            : 'This account is not registered as admin.',
      );
    }

    // Kemas kini nama dan gambar profil dari akaun Google kalau berubah,
    // contohnya akaun lama yang masih guna no. matrik sebagai nama.
    if (actual == UserRole.student) {
      final data = snap.data() ?? {};
      final updates = <String, dynamic>{};
      if (googleName != null &&
          googleName.isNotEmpty &&
          googleName != data['name']) {
        updates['name'] = googleName;
      }
      if (photoUrl != null && photoUrl != data['photoUrl']) {
        updates['photoUrl'] = photoUrl;
      }
      if (updates.isNotEmpty) {
        try {
          await ref.update(updates);
        } catch (_) {
          // Tak kritikal. Login tetap berjaya walaupun profil gagal dikemas kini.
        }
      }
    }
    return actual;
  }

  /// Nama dari akaun Google: cuba providerData dulu, kemudian displayName.
  String? _googleName(User user) {
    for (final info in user.providerData) {
      final name = info.displayName?.trim();
      if (info.providerId == 'google.com' && name != null && name.isNotEmpty) {
        return name;
      }
    }
    final name = user.displayName?.trim();
    return (name == null || name.isEmpty) ? null : name;
  }

  UserRole _parseRole(dynamic value) =>
      value == 'admin' ? UserRole.admin : UserRole.student;

  String _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Email format is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'account-exists-with-different-credential':
        return 'This email is registered with another sign in method.';
      default:
        return 'Login failed (${e.code}).';
    }
  }
}