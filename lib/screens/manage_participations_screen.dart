import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';
import 'participants_screen.dart';
import '../services/cancellation_service.dart';
import '../widgets/faq_widgets.dart';
import 'cancellation_requests_screen.dart';

/// Senarai semua event. Tekan satu event untuk buka Participants & Attendance.
class ManageParticipationsScreen extends StatefulWidget {
  const ManageParticipationsScreen({super.key});

  @override
  State<ManageParticipationsScreen> createState() =>
      _ManageParticipationsScreenState();
}

class _ManageParticipationsScreenState
    extends State<ManageParticipationsScreen> {
  final Stream<List<EventModel>> _events = EventService.instance.watchAll();
  final Stream<int> _pendingRequests =
  CancellationService.instance.pendingCount();
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Manage Participations'),
            const SizedBox(height: 8),
            // Permintaan cancel dari student, dengan bilangan pending
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: StreamBuilder<int>(
                stream: _pendingRequests,
                builder: (context, snap) {
                  final n = snap.data ?? 0;
                  return HelpCategoryTile(
                    icon: LucideIcons.calendarX,
                    label: 'Cancellation Requests',
                    subtitle: n == 0
                        ? 'No pending requests'
                        : '$n waiting for review',
                    badge: n,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CancellationRequestsScreen(),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: SizedBox(
                height: 42,
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                    prefixIcon: const Icon(
                      LucideIcons.search,
                      size: 17,
                      color: AppColors.muted,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(LucideIcons.x, size: 16),
                    ),
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Expanded(
              child: StreamBuilder<List<EventModel>>(
                stream: _events,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _message(
                      LucideIcons.wifiOff,
                      'Could not load events.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final q = _query.trim().toLowerCase();
                  final list = snap.data!
                      .where((e) => q.isEmpty || e.title.toLowerCase().contains(q))
                      .toList()
                    ..sort((a, b) => b.startAt.compareTo(a.startAt));
                  if (list.isEmpty) {
                    return _message(
                      LucideIcons.calendarX,
                      q.isEmpty ? 'No events yet.' : 'No events match "$_query".',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _EventTile(
                      event: list[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ParticipantsScreen(event: list[i]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String text) => Center(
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

class _EventTile extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  const _EventTile({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: availabilityBadge(event),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Base64Image(
                      data: event.posterBase64,
                      width: 116,
                      height: 86,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _meta(LucideIcons.calendarDays, Fmt.date(event.startAt)),
                        const SizedBox(height: 3),
                        _meta(
                          LucideIcons.users,
                          '${event.registeredCount}/${event.capacity}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    children: [
      Icon(icon, size: 13),
      const SizedBox(width: 6),
      Text(
        text,
        style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.muted),
      ),
    ],
  );
}