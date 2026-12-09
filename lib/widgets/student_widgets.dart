import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import 'base64_image.dart';

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Kotak tarikh "03 / NOV" untuk Upcoming Events.
class DateBox extends StatelessWidget {
  final DateTime date;
  const DateBox({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFDADADA),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            Fmt.day(date),
            style: GoogleFonts.inter(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            Fmt.monthShort(date),
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Kad event dalam Browse Events dan Saved.
class StudentEventCard extends StatelessWidget {
  final EventModel event;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  const StudentEventCard({
    super.key,
    required this.event,
    required this.saved,
    required this.onTap,
    required this.onToggleSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Base64Image(
                  data: event.posterBase64,
                  width: 104,
                  height: 76,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Fmt.date(event.startAt),
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.navy,
                      ),
                    ),
                    Text(
                      '${Fmt.time(event.startAt)} - ${Fmt.time(event.endAt)}',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  if (event.isPrivate)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(
                        LucideIcons.lock,
                        size: 14,
                        color: AppColors.badgePrivate,
                      ),
                    ),
                  const SizedBox(height: 40),
                  SaveHeartButton(saved: saved, onTap: onToggleSaved),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SaveHeartButton extends StatelessWidget {
  final bool saved;
  final VoidCallback onTap;
  final double size;

  const SaveHeartButton({
    super.key,
    required this.saved,
    required this.onTap,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 20,
      child: Icon(
        saved ? Icons.favorite : Icons.favorite_border,
        size: size,
        color: AppColors.ink,
      ),
    );
  }
}

/// Penunjuk langkah "1 Submission ---- 2 Done".
class StepIndicator extends StatelessWidget {
  final int step;
  const StepIndicator({super.key, required this.step});

  Widget _dot(int number, String label) {
    final active = step >= number;
    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.navy : const Color(0xFF8A8A8A),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _dot(1, 'Submission'),
        Container(
          width: 48,
          height: 1.5,
          margin: const EdgeInsets.only(top: 10, left: 6, right: 6),
          color: step >= 2 ? AppColors.navy : const Color(0xFF8A8A8A),
        ),
        _dot(2, 'Done'),
      ],
    );
  }
}

/// Kad putih kelabu standard skrin student.
class WhiteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const WhiteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}

/// Ringkasan event: tajuk, tarikh, masa, dan chip di bawah.
class EventSummaryCard extends StatelessWidget {
  final String title;
  final DateTime startAt;
  final Widget? footer;

  const EventSummaryCard({
    super.key,
    required this.title,
    required this.startAt,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(LucideIcons.calendarDays, size: 13),
              const SizedBox(width: 6),
              Text(
                Fmt.dateCompact(startAt),
                style: GoogleFonts.inter(fontSize: 11),
              ),
              const SizedBox(width: 18),
              const Icon(LucideIcons.clock, size: 13),
              const SizedBox(width: 6),
              Text(Fmt.time(startAt), style: GoogleFonts.inter(fontSize: 11)),
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 12),
            Center(child: footer!),
          ],
        ],
      ),
    );
  }
}

class ColorChip extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const ColorChip({
    super.key,
    required this.label,
    required this.background,
    this.foreground = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

ColorChip registrationChip(RegistrationStatus status) {
  switch (status) {
    case RegistrationStatus.registered:
      return const ColorChip(
        label: 'Registered',
        background: AppColors.badgeOpen,
        foreground: Colors.white,
      );
    case RegistrationStatus.pending:
      return const ColorChip(label: 'Pending', background: AppColors.cream);
    case RegistrationStatus.rejected:
      return const ColorChip(
        label: 'Rejected',
        background: AppColors.badgePrivate,
        foreground: Colors.white,
      );
    case RegistrationStatus.revoked:
      return const ColorChip(
        label: 'Revoked',
        background: AppColors.badgePrivate,
        foreground: Colors.white,
      );
  }
}

/// Butang navy penuh (Register Event, Submit, View My Participations).
class NavyButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;

  const NavyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          disabledBackgroundColor: const Color(0xFF8A94B0),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: loading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: Colors.white,
          ),
        )
            : Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;

  const EmptyMessage({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
            ),
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    );
  }
}