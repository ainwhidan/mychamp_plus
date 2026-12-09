import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../models/event_model.dart';

/// Header standard: butang back, tajuk, dan widget pilihan di kanan.
class AdminHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final bool centerTitle;

  const AdminHeader({
    super.key,
    required this.title,
    this.trailing,
    this.centerTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(LucideIcons.chevronLeft, size: 24),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: centerTitle ? TextAlign.center : TextAlign.left,
              style: GoogleFonts.inter(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          SizedBox(
            width: trailing == null ? 48 : null,
            child: trailing,
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
  }
}

const Color _badgeDraft = Color(0xFFB8862F);

/// Badge untuk senarai: Draft, Full, Private, atau Open.
StatusBadge availabilityBadge(EventModel e) {
  if (e.isDraft) {
    return const StatusBadge(label: 'Draft', color: _badgeDraft);
  }
  if (e.isFull) {
    return const StatusBadge(label: 'Full', color: AppColors.badgeFull);
  }
  if (e.isPrivate) {
    return const StatusBadge(label: 'Private', color: AppColors.badgePrivate);
  }
  return const StatusBadge(label: 'Open', color: AppColors.badgeOpen);
}

/// Semua badge untuk Event Details, ikut susunan.
List<StatusBadge> detailBadges(EventModel e) => [
  if (e.isDraft) const StatusBadge(label: 'Draft', color: _badgeDraft),
  if (e.isPrivate)
    const StatusBadge(label: 'Private', color: AppColors.badgePrivate),
  if (!e.isDraft && e.isFull)
    const StatusBadge(label: 'Full', color: AppColors.badgeFull),
  phaseBadge(e),
];

/// Badge untuk detail: Upcoming, Today, atau Completed.
StatusBadge phaseBadge(EventModel e) {
  switch (e.phase) {
    case EventPhase.upcoming:
      return const StatusBadge(label: 'Upcoming', color: AppColors.badgeOpen);
    case EventPhase.today:
      return const StatusBadge(label: 'Today', color: AppColors.badgeToday);
    case EventPhase.completed:
      return const StatusBadge(label: 'Completed', color: AppColors.badgeFull);
  }
}

/// Satu baris info: ikon kiri, label tebal, dan nilai di bawah.
class EventInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? child;
  final bool showDivider;

  const EventInfoRow({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.child,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: Color(0xFF9E9E9E)))
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.ink),
          const SizedBox(width: 26),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                if (child != null)
                  child!
                else
                  Text(
                    value ?? '',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF333333),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}