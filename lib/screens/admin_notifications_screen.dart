import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';
import '../widgets/bell_button.dart';
import '../widgets/event_widgets.dart';
import 'cancellation_requests_screen.dart';
import 'event_details_screen.dart';
import 'manage_payment_screen.dart';

class AdminNotificationsScreen extends StatefulWidget {
  /// Masa admin kali terakhir buka inbox, untuk tanda item baru.
  final DateTime lastSeen;
  const AdminNotificationsScreen({super.key, required this.lastSeen});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  late final Stream<List<AppNotification>> _inbox =
  NotificationService.instance.watchAdminInbox(widget.lastSeen);

  @override
  void initState() {
    super.initState();
    NotificationService.instance.markAdminInboxRead();
  }

  void _open(AppNotification n) {
    final Widget? screen = switch (n.type) {
      NotificationType.newPayment => const ManagePaymentScreen(),
      NotificationType.cancellationRequest =>
      const CancellationRequestsScreen(),
      _ => n.eventId == null ? null : EventDetailsScreen(eventId: n.eventId!),
    };
    if (screen == null) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Notifications'),
            Expanded(
              child: StreamBuilder<List<AppNotification>>(
                stream: _inbox,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _message(
                      LucideIcons.wifiOff,
                      'Could not load notifications.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return _message(
                      LucideIcons.bellOff,
                      'No activity in the last 14 days.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                        unread: !n.read,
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

  Widget _message(IconData icon, String text) {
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
          ],
        ),
      ),
    );
  }
}