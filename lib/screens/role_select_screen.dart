import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../services/auth_service.dart';
import '../widgets/brand.dart';
import 'login_screen.dart';
import 'admin_login_screen.dart';

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  void _open(BuildContext context, UserRole role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => role == UserRole.admin
            ? const AdminLoginScreen()
            : const LoginScreen(role: UserRole.student),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final s = w / 393; // design dibuat dalam lebar 393

    Widget circle() => Container(
      width: w,
      height: w,
      decoration: const BoxDecoration(
        color: AppColors.cream,
        shape: BoxShape.circle,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.sky,
      body: Stack(
        children: [
          Positioned(top: 129 * s, left: 0, child: circle()),
          Positioned(top: 368 * s, left: 0, child: circle()),
          Positioned(
            top: 185 * s,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/upsi_logo.png', width: 92 * s),
                SizedBox(width: 6 * s),
                Image.asset('assets/images/trophy.png', width: 40 * s),
              ],
            ),
          ),
          Positioned(
            top: 322 * s,
            left: 0,
            right: 0,
            child: Center(
              child: BrandTitle(fontSize: 46 * s, myRightPadding: 23 * s),
            ),
          ),
          Positioned(
            top: 440 * s,
            left: 0,
            right: 0,
            child: Center(child: StarCluster(scale: s)),
          ),
          Positioned(
            top: 504 * s,
            left: 0,
            right: 0,
            child: Center(
              child: _RoleButton(
                label: 'Login as Student',
                scale: s,
                onTap: () => _open(context, UserRole.student),
              ),
            ),
          ),
          Positioned(
            top: 565 * s,
            left: 0,
            right: 0,
            child: Center(
              child: _RoleButton(
                label: 'Login as Admin',
                scale: s,
                onTap: () => _open(context, UserRole.admin),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final String label;
  final double scale;
  final VoidCallback onTap;

  const _RoleButton({
    required this.label,
    required this.scale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 185 * scale,
      height: 45 * scale,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14 * scale,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}