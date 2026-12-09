import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';

/// Ikon loceng dengan badge merah untuk notification belum dibaca.
class BellButton extends StatelessWidget {
  final Stream<int> unread;
  final VoidCallback onTap;

  const BellButton({super.key, required this.unread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: unread,
      builder: (context, snap) {
        final count = snap.data ?? 0;
        return IconButton(
          onPressed: onTap,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(LucideIcons.bell, size: 24, color: AppColors.ink),
              if (count > 0)
                Positioned(
                  top: -5,
                  right: -6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 17),
                    height: 17,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE05A5A),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Satu baris notification dalam inbox.
class NotificationTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final String time;
  final bool unread;
  final VoidCallback? onTap;

  const NotificationTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    this.onTap,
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
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        height: 1.35,
                        color: const Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      time,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 4, left: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.navy,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

(IconData, Color) notificationIcon(String type) => switch (type) {
  'paymentApproved' => (LucideIcons.circleCheck, AppColors.badgeOpen),
  'paymentRejected' => (LucideIcons.circleX, AppColors.badgePrivate),
  'newEvent' => (LucideIcons.calendarPlus, AppColors.navy),
  'newPayment' => (LucideIcons.wallet, AppColors.navy),
  'newRegistration' => (LucideIcons.userPlus, AppColors.navy),
  'eventSoon' => (LucideIcons.alarmClock, AppColors.navy),
  'eventStarting' => (LucideIcons.calendarClock, AppColors.navy),
  'checkInOpen' => (LucideIcons.scanLine, AppColors.badgeOpen),
  'registrationRevoked' => (LucideIcons.userX, AppColors.badgePrivate),
  'checkInRevoked' => (LucideIcons.ban, AppColors.badgePrivate),
  'accountSuspended' => (LucideIcons.shieldAlert, AppColors.badgePrivate),
  'accountRestored' => (LucideIcons.shieldCheck, AppColors.badgeOpen),
  'pointsAdjusted' => (LucideIcons.star, AppColors.navy),
  'cancellationDeclined' => (LucideIcons.calendarX, AppColors.badgePrivate),
  'cancellationRequest' => (LucideIcons.calendarX, AppColors.navy),
  'refundCompleted' => (LucideIcons.wallet, AppColors.badgeOpen),
  'newAnnouncement' => (LucideIcons.megaphone, AppColors.navy),
  _ => (LucideIcons.users, AppColors.badgePrivate),
};