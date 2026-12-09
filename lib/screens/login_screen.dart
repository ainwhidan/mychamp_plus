import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/auth_service.dart';
import '../widgets/brand.dart';
import 'home_placeholder.dart';

/// Login student: Google siswa sahaja. Admin guna AdminLoginScreen.
class LoginScreen extends StatefulWidget {
  final UserRole role;
  const LoginScreen({super.key, this.role = UserRole.student});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Ukuran ikut frame Figma lebar 393. Semua nilai didarab dengan skala skrin.
  static const double _designWidth = 393;
  static const double _ellipseHeight = 250;
  static const double _cardTop = 222;
  static const double _cardHeight = 290;

  bool _loading = false;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _google() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final role = await AuthService.instance.signInWithGoogle(UserRole.student);
      if (role != null && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => HomePlaceholder(role: role)),
              (_) => false,
        );
      }
    } on AuthException catch (e) {
      if (mounted) _toast(e.message);
    } catch (_) {
      if (mounted) _toast('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final s = width / _designWidth;

    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: SizedBox(
              width: width,
              height: (_cardTop + _cardHeight) * s,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Ellipse kuning, tepi kiri dan kanan ikut lebar skrin
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: _ellipseHeight * s,
                    child: const ClipOval(
                      child: ColoredBox(color: AppColors.cream),
                    ),
                  ),
                  // Logo UPSI
                  Positioned(
                    top: 102 * s,
                    left: 32 * s,
                    child: Image.asset(
                      'assets/images/upsi_logo.png',
                      width: 90 * s,
                    ),
                  ),
                  // Bintang
                  Positioned(
                    top: 62 * s,
                    left: 146 * s,
                    child: StarCluster(scale: 1.25 * s),
                  ),
                  // Tajuk
                  Positioned(
                    top: 64 * s,
                    right: 44 * s,
                    child: BrandTitle(fontSize: 44 * s),
                  ),
                  Positioned(
                    top: 150 * s,
                    right: 44 * s,
                    child: Text(
                      'Event Participation and\nMyChamp Point Tracker',
                      textAlign: TextAlign.left,
                      style: GoogleFonts.inter(fontSize: 12.5 * s, height: 1.3),
                    ),
                  ),
                  // Kad login
                  Positioned(
                    top: _cardTop * s,
                    left: 32 * s,
                    right: 32 * s,
                    height: _cardHeight * s,
                    child: _card(s),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(double s) {
    return Container(
      padding: EdgeInsets.fromLTRB(24 * s, 40 * s, 24 * s, 0),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24 * s),
      ),
      child: Column(
        children: [
          Text(
            'Sign In to MyChamp+',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 22 * s,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10 * s),
          Text(
            'Log in with your siswa Email',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12 * s),
          ),
          SizedBox(height: 36 * s),
          SizedBox(
            width: 245 * s,
            height: 54 * s,
            child: OutlinedButton(
              onPressed: _loading ? null : _google,
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFE8E8E8),
                side: const BorderSide(color: Color(0xFF9E9E9E)),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6 * s),
                ),
              ),
              child: _loading
                  ? SizedBox(
                width: 22 * s,
                height: 22 * s,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.navy,
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/google_logo.png',
                    width: 18 * s,
                    height: 18 * s,
                    errorBuilder: (_, _, _) => Text(
                      'G',
                      style: TextStyle(
                        fontSize: 16 * s,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  SizedBox(width: 30 * s),
                  Text(
                    'Login with Google',
                    style: GoogleFonts.inter(
                      fontSize: 14.5 * s,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 22 * s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 1 * s),
                child: Icon(
                  LucideIcons.shieldCheck,
                  size: 16 * s,
                  color: AppColors.muted,
                ),
              ),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text(
                  'Only UPSI student accounts '
                      '(${AuthService.studentDomain}) can sign in.',
                  style: GoogleFonts.inter(
                    fontSize: 11 * s,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}