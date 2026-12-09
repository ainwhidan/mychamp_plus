import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../models/registration_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/base64_image.dart';
import '../../widgets/student_widgets.dart';
import 'scan_qr_screen.dart';

/// Tab Check-In: event yang student daftar dan berlangsung hari ini.
class CheckInScreen extends StatefulWidget {
  final VoidCallback onBack;
  const CheckInScreen({super.key, required this.onBack});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Kemas kini butang setiap 30 saat supaya ia aktif sendiri bila check-in dibuka
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                Text(
                  'Events Check-In',
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Your registered events happening today',
                style: GoogleFonts.inter(fontSize: 11.5),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: StreamBuilder<List<RegistrationModel>>(
              stream: _regs,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const EmptyMessage(
                    icon: LucideIcons.wifiOff,
                    text: 'Could not load your events.',
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  );
                }
                final today = snap.data!
                    .where((r) =>
                _isToday(r.eventStartAt) && r.isActive)
                    .toList()
                  ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));
                if (today.isEmpty) {
                  return Center(
                    child: Text(
                      'No events registered today',
                      style: GoogleFonts.inter(fontSize: 12.5),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  itemCount: today.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => _CheckInCard(reg: today[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInCard extends StatelessWidget {
  final RegistrationModel reg;
  const _CheckInCard({required this.reg});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EventModel?>(
      stream: EventService.instance.watchOne(reg.eventId),
      builder: (context, snap) {
        final event = snap.data;
        if (event == null) {
          return const WhiteCard(
            child: SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.navy),
              ),
            ),
          );
        }
        return WhiteCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  color: const Color(0xFF2B2B2B),
                  height: 150,
                  width: double.infinity,
                  child: Base64Image(
                    data: event.posterBase64,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                event.title,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _label('DETAILS'),
              _line('Date: ${Fmt.dateShort(event.startAt)}'),
              _line('Time: ${Fmt.time(event.startAt)}'),
              const SizedBox(height: 12),
              _label('VENUE'),
              _line(event.venue),
              const SizedBox(height: 16),
              _button(context, event),
            ],
          ),
        );
      },
    );
  }

  Widget _button(BuildContext context, EventModel event) {
    final now = DateTime.now();
    String label = 'Check-In';
    String? note;
    VoidCallback? onTap;
    var done = false;

    if (reg.checkInRevoked) {
      label = 'Revoked';
      note = 'Your check-in was revoked by the organiser.';
    } else if (reg.isCheckedIn) {
      done = true;
      label = 'Checked In';
      final earned = reg.pointsAwarded ?? event.points;
      note = earned > 0
          ? 'Recorded at ${Fmt.time(reg.checkedInAt!)}  ·  +$earned pts'
          : 'Attendance recorded at ${Fmt.time(reg.checkedInAt!)}';
    } else if (reg.status == RegistrationStatus.pending) {
      note = 'Check-in is available after your payment is approved.';
    } else if (now.isBefore(event.checkInOpenAt)) {
      note = 'Check-in opens at ${Fmt.time(event.checkInOpenAt)}.';
    } else if (now.isAfter(event.checkInCloseAt)) {
      label = 'Check-In Closed';
      note = 'Check-in closed at ${Fmt.time(event.checkInCloseAt)}.';
    } else {
      note = event.points > 0
          ? 'Open until ${Fmt.time(event.checkInCloseAt)}  ·  '
          'Earn ${event.points} MyChamp points'
          : 'Open until ${Fmt.time(event.checkInCloseAt)}  ·  '
          'Attendance only';
      onTap = () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ScanQrScreen(event: event)),
      );
    }

    return Column(
      children: [
        Center(
          child: SizedBox(
            width: 130,
            height: 34,
            child: FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: done ? AppColors.badgeOpen : AppColors.navy,
                disabledBackgroundColor:
                done ? AppColors.badgeOpen : const Color(0xFFD9D9D9),
                disabledForegroundColor:
                done ? Colors.white : const Color(0xFF9A9A9A),
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              note,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
            ),
          ),
        ],
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(left: 6, bottom: 6),
    child: Text(
      text,
      style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700),
    ),
  );

  Widget _line(String text) => Padding(
    padding: const EdgeInsets.only(left: 22, bottom: 3),
    child: Text(text, style: GoogleFonts.inter(fontSize: 11)),
  );
}