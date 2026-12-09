import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/app_notification.dart';
import '../../services/notification_service.dart';
import '../../widgets/bell_button.dart';
import '../../widgets/student_widgets.dart';
import 'announcement_details_screen.dart';
import 'mychamp_points_screen.dart';
import 'my_profile_screen.dart';
import 'payment_records_screen.dart';
import 'student_shell.dart';
import 'student_event_details_screen.dart';

class StudentNotificationsScreen extends StatefulWidget {
  const StudentNotificationsScreen({super.key});

  @override
  State<StudentNotificationsScreen> createState() =>
      _StudentNotificationsScreenState();
}

class _StudentNotificationsScreenState
    extends State<StudentNotificationsScreen> {
  final Stream<List<AppNotification>> _inbox =
  NotificationService.instance.watchStudentInbox();

  /// Simpan senarai pertama supaya titik "belum baca" kekal masa skrin dibuka.
  Set<String>? _unreadOnOpen;

  @override
  void dispose() {
    NotificationService.instance.markStudentInboxRead();
    super.dispose();
  }

  void _open(AppNotification n) {
    // Check-in dibuka: terus ke tab Check-In
    if (n.type == NotificationType.checkInOpen) {
      StudentShell.tabRequest.value = 2;
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    final Widget screen = switch (n.type) {
      NotificationType.paymentApproved ||
      NotificationType.paymentRejected =>
      const PaymentRecordsScreen(),
      NotificationType.checkInRevoked ||
      NotificationType.pointsAdjusted =>
      const MyChampPointsScreen(),
      NotificationType.accountSuspended ||
      NotificationType.accountRestored =>
      const MyProfileScreen(),
      NotificationType.newAnnouncement =>
          AnnouncementDetailsScreen(announcementId: n.eventId ?? ''),
      _ => StudentEventDetailsScreen(eventId: n.eventId ?? ''),
    };
    if (n.eventId == null && screen is StudentEventDetailsScreen) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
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
                    'Notifications',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: StreamBuilder<List<AppNotification>>(
                stream: _inbox,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const EmptyMessage(
                      icon: LucideIcons.wifiOff,
                      text: 'Could not load notifications.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = snap.data!;
                  _unreadOnOpen ??=
                      list.where((n) => !n.read).map((n) => n.id).toSet();
                  if (list.isEmpty) {
                    return const EmptyMessage(
                      icon: LucideIcons.bellOff,
                      text: 'No notifications yet.\n'
                          'Payment updates and new events will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = list[i];
                      final (icon, color) = notificationIcon(n.type.name);
                      return NotificationTile(
                        icon: icon,
                        iconColor: color,
                        title: n.title,
                        body: n.body,
                        time: Fmt.timeAgo(n.time),
                        unread: _unreadOnOpen!.contains(n.id),
                        onTap: () => _open(n),
                      );
                    },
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