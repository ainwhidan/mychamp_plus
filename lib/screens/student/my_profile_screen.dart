import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../services/student_service.dart';
import '../../widgets/student_widgets.dart';

/// Profil student. Semua maklumat datang dari akaun Google siswa, jadi tak boleh diubah.
class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  Text(
                    'My Profile',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<StudentProfile>(
                stream: StudentService.instance.watchProfile(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const EmptyMessage(
                      icon: LucideIcons.wifiOff,
                      text: 'Could not load your profile.',
                    );
                  }
                  final p = snap.data;
                  if (p == null) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      _header(p),
                      const SizedBox(height: 22),
                      WhiteCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _field(LucideIcons.user, 'Full Name', p.name),
                            _field(
                              LucideIcons.idCard,
                              'Matric Number',
                              p.matricNo,
                            ),
                            _field(LucideIcons.mail, 'Siswa Email', p.email),
                            _field(
                              LucideIcons.graduationCap,
                              'Semester',
                              Fmt.currentSemester(),
                              showDivider: false,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              LucideIcons.info,
                              size: 15,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your details come from your UPSI student Google '
                                  'account and cannot be edited in MyChamp+.',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                height: 1.4,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(StudentProfile p) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          _Avatar(url: p.photoUrl, size: 96),
          const SizedBox(height: 14),
          Text(
            p.name,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            p.matricNo,
            style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _field(
      IconData icon,
      String label,
      String value, {
        bool showDivider = true,
      }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: Color(0xFFCFCFCF)))
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.ink),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.lock, size: 15, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? url;
  final double size;
  const _Avatar({required this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
      ),
      child: Icon(LucideIcons.user, size: size * 0.45, color: AppColors.muted),
    );
    final link = url;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: (link == null || link.isEmpty)
          ? fallback
          : ClipOval(
        child: Image.network(
          link,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
          loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
        ),
      ),
    );
  }
}