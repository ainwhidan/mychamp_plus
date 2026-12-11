import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/semester.dart';
import '../services/config_service.dart';
import '../services/semester_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/faq_widgets.dart';
import '../widgets/settings_widgets.dart';
import 'academic_semester_screen.dart';
import 'admin_help_screen.dart';
import 'admin_profile_screen.dart';
import 'graduation_target_screen.dart';

/// Admin: Settings. Senarai kategori dulu, sama macam FAQ & Help.
class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Settings'),
            Expanded(
              // Column, bukan ListView, supaya stream tak didengar dua kali
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HelpCategoryTile(
                      icon: LucideIcons.user,
                      label: 'Account',
                      subtitle: 'Profile photo, name and password',
                      onTap: () => _open(context, const AdminProfileScreen()),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<SystemSettings>(
                      stream: ConfigService.instance.watch(),
                      builder: (context, snap) => HelpCategoryTile(
                        icon: LucideIcons.star,
                        label: 'MyChamp Points',
                        subtitle: snap.hasData
                            ? 'Graduation target: ${snap.data!.mychampTarget} pts'
                            : 'Graduation target',
                        onTap: () =>
                            _open(context, const GraduationTargetScreen()),
                      ),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<List<SemesterRecord>>(
                      stream: SemesterService.instance.watchAll(),
                      builder: (context, snap) {
                        final records = snap.data ?? const <SemesterRecord>[];
                        String now(StudyLevel l) {
                          final s = SemesterTimeline(l, records).current;
                          return 'Sem ${s.number} ${s.session}';
                        }

                        return HelpCategoryTile(
                          icon: LucideIcons.calendarRange,
                          label: 'Academic Semester',
                          subtitle: snap.hasData
                              ? 'Degree ${now(StudyLevel.degree)}  ·  '
                              'Diploma ${now(StudyLevel.diploma)}'
                              : 'Current semester for Degree and Diploma',
                          onTap: () =>
                              _open(context, const AcademicSemesterScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    HelpCategoryTile(
                      icon: LucideIcons.lifeBuoy,
                      label: 'Help & Support',
                      subtitle: 'FAQ and contact',
                      onTap: () => _open(context, const AdminHelpScreen()),
                    ),
                    const SizedBox(height: 12),
                    HelpCategoryTile(
                      icon: LucideIcons.info,
                      label: 'About',
                      subtitle: 'Version $kAppVersion',
                      onTap: () => _open(context, const _AboutScreen()),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Admin Settings › About. Maklumat sistem.
class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'About'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'MyChamp+',
                      style: GoogleFonts.inter(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'Student participation and MyChamp points',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SettingsSection(
                    title: 'App',
                    children: [
                      SettingsTile(
                        icon: LucideIcons.tag,
                        title: 'Version',
                        subtitle: kAppVersion,
                      ),
                      SettingsTile(
                        icon: LucideIcons.building2,
                        title: 'Institution',
                        subtitle: 'Universiti Pendidikan Sultan Idris',
                      ),
                      SettingsTile(
                        icon: LucideIcons.layers,
                        title: 'Built with',
                        subtitle: 'Flutter and Firebase',
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SettingsSection(
                    title: 'Reports',
                    footer: 'Semester reports generated by MyChamp+ summarise '
                        'events attended and points earned. They are not an '
                        'official university transcript.',
                    children: [
                      SettingsTile(
                        icon: LucideIcons.fileText,
                        title: 'Semester Reports',
                        subtitle: 'For reference only',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}