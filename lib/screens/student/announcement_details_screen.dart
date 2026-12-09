import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/announcement_model.dart';
import '../../services/announcement_service.dart';
import '../../services/reminder_service.dart';
import '../../widgets/base64_image.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/settings_widgets.dart';
import '../../widgets/student_widgets.dart';

/// Student: butiran announcement. Tiada butang daftar.
class AnnouncementDetailsScreen extends StatefulWidget {
  final String announcementId;
  const AnnouncementDetailsScreen({super.key, required this.announcementId});

  @override
  State<AnnouncementDetailsScreen> createState() =>
      _AnnouncementDetailsScreenState();
}

class _AnnouncementDetailsScreenState extends State<AnnouncementDetailsScreen> {
  late final Stream<AnnouncementModel?> _item =
  AnnouncementService.instance.watchOne(widget.announcementId);
  bool _reminderOn = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    ReminderService.hasAnnouncementReminder(widget.announcementId).then((on) {
      if (mounted) setState(() => _reminderOn = on);
    });
  }

  Future<void> _toggleReminder(AnnouncementModel a) async {
    setState(() => _busy = true);
    final on = await ReminderService.setAnnouncementReminder(a, !_reminderOn);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reminderOn = on;
    });
    showToast(
      context,
      on ? 'Reminder set for 1 hour before it starts.' : 'Reminder removed.',
    );
  }

  Future<void> _openLink(String link) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) showToast(context, 'Could not open the link.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'Announcement'),
            Expanded(
              child: StreamBuilder<AnnouncementModel?>(
                stream: _item,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final a = snap.data;
                  if (a == null || !a.isPublished) {
                    return Center(
                      child: Text(
                        'This announcement is no longer available.',
                        style: GoogleFonts.inter(color: AppColors.muted),
                      ),
                    );
                  }
                  return _content(a);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(AnnouncementModel a) {
    final canRemind =
        a.startAt != null && a.startAt!.isAfter(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (a.posterBase64 != null) ...[
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ImageViewerScreen(title: a.title, data: a.posterBase64!),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Base64Image(data: a.posterBase64),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ANNOUNCEMENT',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                a.title,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Supaya student tak keliru kenapa tiada butang daftar
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(LucideIcons.info, size: 16, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Open to everyone. No registration needed. '
                      'No MyChamp points.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (a.startAt != null || a.venue != null)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                if (a.startAt != null) ...[
                  _infoRow(
                    LucideIcons.calendarDays,
                    'Date',
                    Fmt.date(a.startAt!),
                  ),
                  _infoRow(
                    LucideIcons.clock,
                    'Time',
                    a.endAt != null
                        ? '${Fmt.time(a.startAt!)} - ${Fmt.time(a.endAt!)}'
                        : Fmt.time(a.startAt!),
                  ),
                ],
                if (a.venue != null)
                  _infoRow(LucideIcons.mapPin, 'Venue', a.venue!),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            a.description,
            style: GoogleFonts.inter(fontSize: 13, height: 1.5),
          ),
        ),
        const SizedBox(height: 20),
        if (a.link != null) ...[
          BlackPillButton(
            label: 'Open Link',
            onPressed: () => _openLink(a.link!),
          ),
          const SizedBox(height: 10),
        ],
        if (canRemind)
          OutlinePillButton(
            label: _busy
                ? 'Please wait...'
                : (_reminderOn ? 'Reminder Set (tap to remove)' : 'Remind Me'),
            onPressed: _busy ? null : () => _toggleReminder(a),
          ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: AppColors.muted,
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