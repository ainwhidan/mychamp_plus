import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../widgets/event_widgets.dart';
import '../widgets/faq_widgets.dart';
import 'create_announcement_screen.dart';
import 'create_event_screen.dart';
import 'manage_announcements_screen.dart';
import 'manage_events_screen.dart';
import '../widgets/admin_calendar.dart';

/// Admin: pilih untuk urus Events atau Announcements.
class ManageHubScreen extends StatelessWidget {
  const ManageHubScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Events & Announcements'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  HelpCategoryTile(
                    icon: LucideIcons.calendarDays,
                    label: 'Events',
                    subtitle: 'With registration, check-in and points',
                    onTap: () => _open(context, const ManageEventsScreen()),
                  ),
                  const SizedBox(height: 12),
                  HelpCategoryTile(
                    icon: LucideIcons.megaphone,
                    label: 'Announcements',
                    subtitle: 'Open to everyone, no registration or points',
                    onTap: () =>
                        _open(context, const ManageAnnouncementsScreen()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Butang Create di bottom bar: pilih Event atau Announcement.
Future<void> showCreateChoice(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.adminBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      void go(Widget screen) {
        Navigator.pop(sheetContext);
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.fieldBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Create',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              HelpCategoryTile(
                icon: LucideIcons.calendarPlus,
                label: 'Event',
                subtitle: 'Students register, check in and earn points',
                onTap: () => go(const CreateEventScreen()),
              ),
              const SizedBox(height: 12),
              HelpCategoryTile(
                icon: LucideIcons.megaphone,
                label: 'Announcement',
                subtitle: 'Information for everyone, no registration',
                onTap: () => go(const CreateAnnouncementScreen()),
              ),
              const SizedBox(height: 12),
              HelpCategoryTile(
                icon: LucideIcons.listChecks,
                label: 'To Do',
                subtitle: 'A personal task on your calendar',
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAddTodoSheet(context);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}