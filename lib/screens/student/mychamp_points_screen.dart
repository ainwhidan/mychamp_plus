import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/registration_model.dart';
import '../../services/config_service.dart';
import '../../services/discipline_service.dart';
import '../../services/student_service.dart';
import '../../widgets/student_widgets.dart';
import 'student_event_details_screen.dart';

/// Jumlah MyChamp points dan senarai event yang memberi points.
class MyChampPointsScreen extends StatefulWidget {
  const MyChampPointsScreen({super.key});

  @override
  State<MyChampPointsScreen> createState() => _MyChampPointsScreenState();
}

class _MyChampPointsScreenState extends State<MyChampPointsScreen> {
  final Stream<StudentProfile> _profile =
  StudentService.instance.watchProfile();
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();
  final Stream<SystemSettings> _config = ConfigService.instance.watch();
  final Stream<StudentProfile> _targetProfile =
  StudentService.instance.watchProfile();
  final Stream<List<PointAdjustment>> _adjustments = DisciplineService.instance
      .watchAdjustments(FirebaseAuth.instance.currentUser?.uid ?? '_');

  int _pointsOf(RegistrationModel r) => r.pointsAwarded ?? r.eventPoints ?? 0;

  void _open(RegistrationModel r) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentEventDetailsScreen(eventId: r.eventId),
      ),
    );
  }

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
                    'MyChamp Points',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<RegistrationModel>>(
                stream: _regs,
                builder: (context, snap) {
                  final all = snap.data ?? const <RegistrationModel>[];
                  final now = DateTime.now();
                  final earned = all.where((r) => r.isCheckedIn).toList()
                    ..sort((a, b) => b.eventStartAt.compareTo(a.eventStartAt));
                  final upcoming = all
                      .where((r) =>
                  !r.isCheckedIn &&
                      r.status == RegistrationStatus.registered &&
                      r.eventStartAt.isAfter(now))
                      .toList()
                    ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      _pointsCard(earned.length),
                      const SizedBox(height: 12),
                      _targetBar(),
                      const SizedBox(height: 24),
                      _sectionTitle('Points History'),
                      const SizedBox(height: 10),
                      if (snap.hasError)
                        _hint('Could not load your points history.')
                      else if (!snap.hasData)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.navy,
                            ),
                          ),
                        )
                      else if (earned.isEmpty)
                          _hint(
                            'No points yet. Check in at an event to earn '
                                'MyChamp points.',
                          )
                        else
                          for (final r in earned) ...[
                            _PointTile(
                              reg: r,
                              points: _pointsOf(r),
                              earned: true,
                              onTap: () => _open(r),
                            ),
                            const SizedBox(height: 10),
                          ],
                      _adjustmentSection(),
                      if (upcoming.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _sectionTitle('Upcoming Points'),
                        const SizedBox(height: 4),
                        Text(
                          'Check in at these events to collect the points.',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final r in upcoming) ...[
                          _PointTile(
                            reg: r,
                            points: _pointsOf(r),
                            earned: false,
                            onTap: () => _open(r),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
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

  Widget _pointsCard(int eventsAttended) {
    return Container(
      padding: const EdgeInsets.fromLTRB(26, 18, 22, 18),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: StreamBuilder<StudentProfile>(
        stream: _profile,
        builder: (context, snap) {
          final points = snap.data?.points;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your MyChamp+ Points',
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          points == null ? '...' : '$points',
                          style: GoogleFonts.inter(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'pts',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Points recorded in MyChamp+',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.calendarCheck, size: 13),
                          const SizedBox(width: 6),
                          Text(
                            '$eventsAttended '
                                '${eventsAttended == 1 ? 'event' : 'events'} attended',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Image.asset(
                'assets/images/trophy.png',
                width: 56,
                errorBuilder: (_, _, _) =>
                const Icon(LucideIcons.trophy, size: 44),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Kemajuan ke arah sasaran MyChamp semester (ditetapkan admin).
  Widget _targetBar() {
    return StreamBuilder<SystemSettings>(
      stream: _config,
      builder: (context, configSnap) {
        final target = configSnap.data?.mychampTarget;
        if (target == null || target <= 0) return const SizedBox.shrink();
        return StreamBuilder<StudentProfile>(
          stream: _targetProfile,
          builder: (context, snap) {
            final points = snap.data?.points ?? 0;
            final progress = (points / target).clamp(0.0, 1.0);
            final reached = points >= target;
            return Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Graduation Target',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$points / $target pts',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: reached ? AppColors.badgeOpen : AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.white,
                      color: reached ? AppColors.badgeOpen : AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reached
                        ? 'Target reached. Well done!'
                        : '${target - points} more points to reach your target.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Pelarasan manual oleh admin, supaya jumlah points sentiasa boleh dijejak.
  Widget _adjustmentSection() {
    return StreamBuilder<List<PointAdjustment>>(
      stream: _adjustments,
      builder: (context, snap) {
        final list = snap.data ?? const <PointAdjustment>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _sectionTitle('Adjustments'),
            const SizedBox(height: 4),
            Text(
              'Changes made by the organiser to correct your record.',
              style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            for (final a in list) ...[
              _AdjustmentTile(item: a),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600),
  );

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      text,
      style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
    ),
  );
}

class _PointTile extends StatelessWidget {
  final RegistrationModel reg;
  final int points;
  final bool earned;
  final VoidCallback onTap;

  const _PointTile({
    required this.reg,
    required this.points,
    required this.earned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final checkedIn = reg.checkedInAt;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              DateBox(date: reg.eventStartAt),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reg.eventTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      earned && checkedIn != null
                          ? 'Checked in at ${Fmt.time(checkedIn)}'
                          : '${Fmt.time(reg.eventStartAt)}  ·  ${reg.eventVenue}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: earned ? AppColors.navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: earned
                      ? null
                      : Border.all(color: AppColors.fieldBorder),
                ),
                child: Text(
                  '+$points pts',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: earned ? Colors.white : AppColors.muted,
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

class _AdjustmentTile extends StatelessWidget {
  final PointAdjustment item;
  const _AdjustmentTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final added = item.delta > 0;
    final when = item.createdAt;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            added ? LucideIcons.circlePlus : LucideIcons.circleMinus,
            size: 22,
            color: added ? AppColors.badgeOpen : AppColors.badgePrivate,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.reason,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (when != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${Fmt.dateCompact(when)}  ·  ${Fmt.time(when)}',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${added ? '+' : ''}${item.delta} pts',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: added ? AppColors.badgeOpen : AppColors.badgePrivate,
            ),
          ),
        ],
      ),
    );
  }
}