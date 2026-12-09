import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/semester.dart';
import '../services/event_service.dart';
import '../services/report_service.dart';

/// Jana dan kongsi laporan, dengan mesej ralat yang mesra pengguna.
Future<void> downloadSemesterReport(
    BuildContext context, {
      required ReportStudent student,
      required Semester semester,
    }) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('Preparing report for ${semester.label}...')),
    );
  try {
    await ReportService.instance.shareReport(
      student: student,
      semester: semester,
    );
    messenger.hideCurrentSnackBar();
  } on EventException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  }
}

/// Tajuk semester dengan jumlah points dan butang muat turun di tepi.
class SemesterHeader extends StatefulWidget {
  final SemesterSummary summary;
  final ReportStudent student;

  /// Warna teks: gelap untuk latar cerah (admin), boleh ditukar.
  final Color textColor;

  const SemesterHeader({
    super.key,
    required this.summary,
    required this.student,
    this.textColor = AppColors.ink,
  });

  @override
  State<SemesterHeader> createState() => _SemesterHeaderState();
}

class _SemesterHeaderState extends State<SemesterHeader> {
  bool _busy = false;

  Future<void> _download() async {
    setState(() => _busy = true);
    await downloadSemesterReport(
      context,
      student: widget.student,
      semester: widget.summary.semester,
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 0, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        s.semester.label,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: widget.textColor,
                        ),
                      ),
                    ),
                    if (s.semester.isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.navy,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Current',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${s.eventsAttended} attended  ·  ${s.points} pts',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          _busy
              ? const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.navy,
              ),
            ),
          )
              : IconButton(
            onPressed: _download,
            tooltip: 'Download report',
            icon: const Icon(
              LucideIcons.download,
              size: 20,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}