import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/semester.dart';
import '../../models/registration_model.dart';
import '../../services/semester_service.dart';
import '../../services/report_service.dart';
import '../../services/student_service.dart';
import '../../widgets/report_widgets.dart';
import '../../widgets/settings_widgets.dart';

/// Student: senarai semester, dengan butang muat turun laporan PDF.
class SemesterReportsScreen extends StatefulWidget {
  const SemesterReportsScreen({super.key});

  @override
  State<SemesterReportsScreen> createState() => _SemesterReportsScreenState();
}

class _SemesterReportsScreenState extends State<SemesterReportsScreen> {
  final Stream<StudentProfile> _profile =
  StudentService.instance.watchProfile();
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();
  final Stream<List<SemesterRecord>> _semesters =
  SemesterService.instance.watchAll();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'Semester Reports'),
            Expanded(
              child: StreamBuilder<StudentProfile>(
                stream: _profile,
                builder: (context, profileSnap) {
                  final p = profileSnap.data;
                  return StreamBuilder<List<SemesterRecord>>(
                    stream: _semesters,
                    builder: (context, semSnap) =>
                        StreamBuilder<List<RegistrationModel>>(
                          stream: _regs,
                          builder: (context, snap) {
                            final records = semSnap.data;
                            if (p == null || records == null || !snap.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.navy,
                                ),
                              );
                            }
                            final student = ReportStudent(
                              uid: p.uid,
                              name: p.name,
                              email: p.email,
                            );
                            final semesters = ReportService.summarise(
                              snap.data!,
                              student: student,
                              records: records,
                            );
                            return ListView(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                              children: [
                                Container(
                                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        LucideIcons.fileText,
                                        size: 18,
                                        color: AppColors.navy,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Download a PDF of the events you '
                                                  'attended and the MyChamp points you '
                                                  'earned in each semester. You can save '
                                                  'it or share it.',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                height: 1.4,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Programme: ${student.level.label}',
                                              style: GoogleFonts.inter(
                                                fontSize: 11,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                for (final s in semesters) ...[
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: SemesterHeader(
                                      summary: s,
                                      student: student,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            );
                          },
                        ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}