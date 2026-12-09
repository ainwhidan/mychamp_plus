import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../widgets/student_widgets.dart';
import 'student_shell.dart';

class CheckInSuccessScreen extends StatelessWidget {
  final EventModel event;
  final DateTime time;
  final int points;

  const CheckInSuccessScreen({
    super.key,
    required this.event,
    required this.time,
    required this.points,
  });

  void _backHome(BuildContext context) {
    StudentShell.tabRequest.value = 0;
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backHome(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.sky,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _backHome(context),
                      icon: const Icon(LucideIcons.chevronLeft),
                    ),
                    Text(
                      'Check-In Success',
                      style: GoogleFonts.inter(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 40, 32, 24),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.badgeCheck,
                        size: 80,
                        color: AppColors.ink,
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Attendance Recorded!',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your attendance for this event\nhave been successfully recorded.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 11.5, height: 1.4),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 20, 10),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.clock, size: 18),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Check-In Time',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${Fmt.time(time)}, ${Fmt.dateCompact(time)}',
                                  style: GoogleFonts.inter(fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ColorChip(
                        label: '+$points MyChamp points',
                        background: AppColors.navy,
                        foreground: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        event.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 44),
                      NavyButton(
                        label: 'Back to Home',
                        height: 46,
                        onPressed: () => _backHome(context),
                      ),
                    ],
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