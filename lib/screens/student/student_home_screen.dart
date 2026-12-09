import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/base64_image.dart';
import '../../widgets/student_widgets.dart';
import '../../services/notification_service.dart';
import '../../widgets/bell_button.dart';
import 'mychamp_points_screen.dart';
import 'notifications_screen.dart';
import 'student_event_details_screen.dart';
import '../../widgets/announcement_widgets.dart';

class StudentHomeScreen extends StatefulWidget {
  final VoidCallback onOpenMenu;
  final VoidCallback onLogout;
  final VoidCallback onSeeAll;

  const StudentHomeScreen({
    super.key,
    required this.onOpenMenu,
    required this.onLogout,
    required this.onSeeAll,
  });

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  final Stream<StudentProfile> _profile =
  StudentService.instance.watchProfile();
  final Stream<List<EventModel>> _events =
  EventService.instance.watchPublicEvents();
  final Stream<int> _unread = NotificationService.instance.watchStudentUnread();

  void _openEvent(EventModel e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentEventDetailsScreen(eventId: e.id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<EventModel>>(
        stream: _events,
        builder: (context, snap) {
          final all = snap.data ?? const <EventModel>[];
          final now = DateTime.now();

          // What's New: event yang paling baru dicipta dan belum berlalu
          final whatsNew = all.where((e) => e.endAt.isAfter(now)).toList()
            ..sort((a, b) => (b.createdAt ?? b.startAt)
                .compareTo(a.createdAt ?? a.startAt));
          final upcoming = all.where((e) => e.startAt.isAfter(now)).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              _header(),
              const SizedBox(height: 12),
              _pointsCard(),
              const SizedBox(height: 24),
              _title('What\'s New?'),
              const SizedBox(height: 10),
              if (snap.hasError)
                _hint('Could not load events. Check your connection.')
              else if (!snap.hasData)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  ),
                )
              else if (whatsNew.isEmpty)
                  _hint('No new events yet. Check back soon.')
                else
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: whatsNew.length > 6 ? 6 : whatsNew.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => _NewEventTile(
                        event: whatsNew[i],
                        onTap: () => _openEvent(whatsNew[i]),
                      ),
                    ),
                  ),
              const AnnouncementStrip(),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(child: _title('Upcoming Events')),
                  TextButton(
                    onPressed: widget.onSeeAll,
                    style: TextButton.styleFrom(foregroundColor: AppColors.navy),
                    child: Text(
                      'See All',
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (snap.hasData && upcoming.isEmpty)
                _hint('No upcoming events right now.'),
              for (final e in upcoming.take(3)) ...[
                _UpcomingTile(event: e, onTap: () => _openEvent(e)),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        IconButton(
          onPressed: widget.onOpenMenu,
          icon: const Icon(LucideIcons.menu, size: 26),
        ),
        const Spacer(),
        BellButton(
          unread: _unread,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const StudentNotificationsScreen(),
            ),
          ),
        ),
        IconButton(
          onPressed: widget.onLogout,
          icon: const Icon(LucideIcons.logOut, size: 24),
        ),
      ],
    );
  }

  Widget _pointsCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(26, 18, 22, 16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: StreamBuilder<StudentProfile>(
        stream: _profile,
        builder: (context, snap) {
          final points = snap.data?.points;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your MyChamp+ Points',
                          style: GoogleFonts.inter(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              points == null ? '...' : '$points',
                              style: GoogleFonts.inter(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                'pts',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Points recorded in MyChamp+',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Image.asset(
                    'assets/images/trophy.png',
                    width: 46,
                    errorBuilder: (_, _, _) =>
                    const Icon(LucideIcons.trophy, size: 40),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 34,
                child: FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyChampPointsScreen(),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.card,
                    foregroundColor: AppColors.ink,
                    shape: const StadiumBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'View Point History',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(LucideIcons.arrowRight, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _title(String text) => Text(
    text,
    style: GoogleFonts.inter(fontSize: 21, fontWeight: FontWeight.w600),
  );

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(
      text,
      style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
    ),
  );
}

class _NewEventTile extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _NewEventTile({required this.event, required this.onTap});

  bool get _isNew {
    final created = event.createdAt;
    return created != null &&
        DateTime.now().difference(created) < const Duration(days: 7);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 158,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Base64Image(
                        data: event.posterBase64,
                        width: 138,
                        height: 70,
                      ),
                    ),
                    if (_isNew)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'New',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(
                    event.title.toUpperCase(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(LucideIcons.calendarDays, size: 11),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        Fmt.dateShort(event.startAt),
                        style: GoogleFonts.inter(fontSize: 9.5),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_circle_right,
                      size: 15,
                      color: Color(0xFF6B6B6B),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingTile extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _UpcomingTile({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
          child: Row(
            children: [
              DateBox(date: event.startAt),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _meta(LucideIcons.mapPin, event.venue),
                    const SizedBox(height: 3),
                    _meta(
                      LucideIcons.clock,
                      '${Fmt.time(event.startAt)} - ${Fmt.time(event.endAt)}',
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 12),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
        ),
      ),
    ],
  );
}