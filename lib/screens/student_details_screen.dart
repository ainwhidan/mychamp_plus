import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/registration_model.dart';
import '../core/semester.dart';
import '../services/report_service.dart';
import '../services/semester_service.dart';
import '../services/student_admin_service.dart';
import '../widgets/admin_event_widgets.dart';
import '../widgets/app_menu.dart';
import '../widgets/event_widgets.dart';
import '../widgets/report_widgets.dart';
import '../widgets/student_admin_widgets.dart';
import 'participation_details_screen.dart';

enum _StudentAction { suspend, adjustPoints, email }

/// Admin: profil seorang student dan semua event yang dia sertai.
class StudentDetailsScreen extends StatefulWidget {
  final String uid;
  const StudentDetailsScreen({super.key, required this.uid});

  @override
  State<StudentDetailsScreen> createState() => _StudentDetailsScreenState();
}

class _StudentDetailsScreenState extends State<StudentDetailsScreen> {
  late final Stream<StudentSummary?> _student = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.uid)
      .snapshots()
      .map((d) => d.exists ? StudentSummary.fromDoc(d) : null);

  late final Stream<List<RegistrationModel>> _regs = FirebaseFirestore.instance
      .collection('registrations')
      .where('uid', isEqualTo: widget.uid)
      .snapshots()
      .map((s) => s.docs.map(RegistrationModel.fromDoc).toList()
    ..sort((a, b) => b.eventStartAt.compareTo(a.eventStartAt)));

  final Stream<List<SemesterRecord>> _semesters =
  SemesterService.instance.watchAll();

  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onAction(_StudentAction action, StudentSummary s) {
    switch (action) {
      case _StudentAction.suspend:
        showSuspendSheet(context, s);
      case _StudentAction.adjustPoints:
        showAdjustPointsSheet(context, s);
      case _StudentAction.email:
        emailStudent(context, s);
    }
  }

  Widget _menu(StudentSummary s) {
    return AppMenuButton<_StudentAction>(
      onSelected: (a) => _onAction(a, s),
      items: [
        s.suspended
            ? const AppMenuItem(
          value: _StudentAction.suspend,
          icon: LucideIcons.shieldCheck,
          label: 'Lift Suspension',
          color: AppColors.badgeOpen,
        )
            : const AppMenuItem(
          value: _StudentAction.suspend,
          icon: LucideIcons.ban,
          label: 'Suspend Account',
          color: AppColors.badgePrivate,
        ),
        const AppMenuItem(
          value: _StudentAction.adjustPoints,
          icon: LucideIcons.star,
          label: 'Adjust Points',
        ),
        const AppMenuItem(
          value: _StudentAction.email,
          icon: LucideIcons.mail,
          label: 'Email Student',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: StreamBuilder<StudentSummary?>(
          stream: _student,
          builder: (context, studentSnap) {
            final s = studentSnap.data;
            return Column(
              children: [
                AdminHeader(
                  title: 'Student Details',
                  trailing: s == null ? null : _menu(s),
                ),
                if (s == null)
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    ),
                  )
                else
                  Expanded(child: _content(s)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _content(StudentSummary s) {
    return StreamBuilder<List<SemesterRecord>>(
      stream: _semesters,
      builder: (context, semSnap) => StreamBuilder<List<RegistrationModel>>(
        stream: _regs,
        builder: (context, snap) {
          // Semester ikut tahap student (D = Degree, E = Diploma)
          final records = semSnap.data ?? const <SemesterRecord>[];
          final student =
          ReportStudent(uid: s.uid, name: s.name, email: s.email);
          final timeline = SemesterTimeline(student.level, records);
          final all = snap.data ?? const <RegistrationModel>[];
          final attended = all.where((r) => r.isCheckedIn).length;
          final q = _query.trim().toLowerCase();
          final list = all
              .where((r) => q.isEmpty || r.eventTitle.toLowerCase().contains(q))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              StudentInfoCard(student: s),
              if (s.suspended) ...[
                const SizedBox(height: 10),
                SuspendedBanner(student: s),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StatBox(value: '${s.points}', label: 'Points'),
                  const SizedBox(width: 14),
                  StatBox(value: '$attended', label: 'Events'),
                ],
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText: 'Search event',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                      prefixIcon: const Icon(
                        LucideIcons.search,
                        size: 15,
                        color: AppColors.muted,
                      ),
                      filled: true,
                      fillColor: AppColors.card,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!snap.hasData)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  ),
                )
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    all.isEmpty
                        ? 'This student has not joined any events yet.'
                        : 'No events match "$_query".',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
                  ),
                )
              else
              // Senarai dipecahkan ikut semester, terbaru dulu
                for (final summary in ReportService.summarise(
                  list,
                  student: student,
                  records: records,
                ))
                  if (list.any((r) =>
                  timeline.of(r.eventStartAt) == summary.semester)) ...[
                    SemesterHeader(summary: summary, student: student),
                    for (final r in list.where((r) =>
                    timeline.of(r.eventStartAt) == summary.semester)) ...[
                      _EventRow(reg: r, student: s),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                  ],
            ],
          );
        },
      ),
    );
  }
}

/// Cip status untuk satu participation dari sudut admin.
(String, Color)? participationChip(RegistrationModel reg) {
  if (reg.isRevoked) return ('Revoked', AppColors.badgePrivate);
  if (reg.checkInRevoked) return ('Check-in revoked', AppColors.badgePrivate);
  if (reg.isCheckedIn) return ('Completed', AppColors.badgeOpen);
  final past = reg.eventStartAt.isBefore(DateTime.now());
  return switch (reg.status) {
    RegistrationStatus.pending => ('Pending', const Color(0xFFB8862F)),
    RegistrationStatus.rejected => ('Rejected', AppColors.badgePrivate),
    RegistrationStatus.revoked => ('Revoked', AppColors.badgePrivate),
    RegistrationStatus.registered =>
    past ? ('Absent', const Color(0xFF8E8E93)) : ('Registered', AppColors.navy),
  };
}

class _EventRow extends StatelessWidget {
  final RegistrationModel reg;
  final StudentSummary student;
  const _EventRow({required this.reg, required this.student});

  @override
  Widget build(BuildContext context) {
    final chip = participationChip(reg);
    final points = reg.pointsAwarded ?? reg.eventPoints ?? 0;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ParticipationDetailsScreen(
              registrationId: reg.id,
              student: student,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 14, 14, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reg.eventTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      reg.isCheckedIn
                          ? '${Fmt.dateCompact(reg.eventStartAt)} · $points pts'
                          : Fmt.dateCompact(reg.eventStartAt),
                      style: GoogleFonts.inter(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              if (chip != null)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: chip.$2,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    chip.$1,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}