import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';

/// Tunjuk event macam yang student akan nampak, sebelum publish.
class PreviewEventScreen extends StatefulWidget {
  final EventModel event;
  const PreviewEventScreen({super.key, required this.event});

  @override
  State<PreviewEventScreen> createState() => _PreviewEventScreenState();
}

class _PreviewEventScreenState extends State<PreviewEventScreen> {
  bool _publishing = false;

  Future<void> _publish() async {
    setState(() => _publishing = true);
    try {
      await EventService.instance.save(widget.event);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.event.id == null
                  ? 'Event published.'
                  : 'Event updated.',
            ),
          ),
        );
      Navigator.pop(context, true);
    } on EventException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Preview Event', centerTitle: false),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(24, 4, 24, 14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _poster(context, e),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              children: [
                                if (e.category.isNotEmpty)
                                  _chip(e.category, AppColors.cream),
                                if (e.isPrivate)
                                  _chip('Private', const Color(0xFFF2D6D6)),
                                _chip(
                                  e.isPaid ? Fmt.money(e.fee) : 'Free',
                                  e.isPaid
                                      ? const Color(0xFFF2D6D6)
                                      : const Color(0xFFD6EBDD),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              e.title,
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      EventInfoRow(
                        icon: LucideIcons.calendarDays,
                        label: 'Date',
                        value: Fmt.dateShort(e.startAt),
                      ),
                      EventInfoRow(
                        icon: LucideIcons.clock,
                        label: 'Time',
                        value: '${Fmt.time(e.startAt)} - ${Fmt.time(e.endAt)}',
                      ),
                      EventInfoRow(
                        icon: LucideIcons.mapPin,
                        label: 'Venue',
                        value: e.venue,
                      ),
                      EventInfoRow(
                        icon: LucideIcons.award,
                        label: 'MyChamp Points',
                        value: '${e.points} pts',
                      ),
                      EventInfoRow(
                        icon: LucideIcons.users,
                        label: 'Participant Limit',
                        value: '${e.capacity} participants',
                      ),
                      EventInfoRow(
                        icon: e.isPrivate ? LucideIcons.lock : LucideIcons.globe,
                        label: 'Visibility',
                        value: e.isPrivate
                            ? 'Private, invite code only'
                            : 'Public, all students',
                      ),
                      EventInfoRow(
                        icon: LucideIcons.scanLine,
                        label: 'Check-In',
                        value:
                        '${Fmt.time(e.checkInOpenAt)} - ${Fmt.time(e.checkInCloseAt)}',
                        showDivider: false,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                        child: Text(
                          'About this event',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                        child: Text(
                          e.description,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            height: 1.5,
                            color: const Color(0xFF333333),
                          ),
                        ),
                      ),
                      if (e.isPaid && e.bankQrBase64 != null) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                          child: Text(
                            'Payment QR',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Base64Image(
                                data: e.bankQrBase64,
                                width: 150,
                                height: 150,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinePillButton(
                      label: 'Edit',
                      onPressed: _publishing
                          ? null
                          : () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 3,
                    child: BlackPillButton(
                      label: e.id == null ? 'Publish Event' : 'Publish Changes',
                      loading: _publishing,
                      onPressed: _publish,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _poster(BuildContext context, EventModel e) {
    final data = e.posterBase64;
    return GestureDetector(
      onTap: data == null
          ? null
          : () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ImageViewerScreen(title: 'Event Poster', data: data),
        ),
      ),
      child: Container(
        color: const Color(0xFF2B2B2B),
        height: 240,
        width: double.infinity,
        child: Base64Image(data: data, fit: BoxFit.contain),
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}