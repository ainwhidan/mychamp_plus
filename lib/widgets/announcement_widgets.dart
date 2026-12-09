import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/announcement_model.dart';
import '../screens/student/announcement_details_screen.dart';
import '../services/announcement_service.dart';
import 'base64_image.dart';

/// Home student: tajuk "Announcements" dan kad mendatar.
/// Tiada apa dipaparkan kalau tiada announcement aktif.
class AnnouncementStrip extends StatefulWidget {
  const AnnouncementStrip({super.key});

  @override
  State<AnnouncementStrip> createState() => _AnnouncementStripState();
}

class _AnnouncementStripState extends State<AnnouncementStrip> {
  final Stream<List<AnnouncementModel>> _items =
  AnnouncementService.instance.watchPublished();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AnnouncementModel>>(
      stream: _items,
      builder: (context, snap) {
        final list = snap.data ?? const <AnnouncementModel>[];
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 26),
            Text(
              'Announcements',
              style: GoogleFonts.inter(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length > 8 ? 8 : list.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => AnnouncementCard(announcement: list[i]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  const AnnouncementCard({super.key, required this.announcement});

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AnnouncementDetailsScreen(announcementId: a.id!),
          ),
        ),
        child: SizedBox(
          width: 250,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: a.posterBase64 == null
                      ? Container(
                    width: 72,
                    height: 92,
                    color: AppColors.cream,
                    child: const Icon(LucideIcons.megaphone, size: 26),
                  )
                      : Base64Image(
                    data: a.posterBase64,
                    width: 72,
                    height: 92,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (a.pinned) ...[
                            const Icon(
                              LucideIcons.pin,
                              size: 12,
                              color: AppColors.navy,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            'ANNOUNCEMENT',
                            style: GoogleFonts.inter(
                              fontSize: 8.5,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          a.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                      Text(
                        a.startAt != null
                            ? Fmt.dateCompact(a.startAt!)
                            : 'Open to everyone',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}