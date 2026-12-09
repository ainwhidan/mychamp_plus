import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';
import 'create_event_screen.dart';
import 'event_details_screen.dart';

class ManageEventsScreen extends StatefulWidget {
  const ManageEventsScreen({super.key});

  @override
  State<ManageEventsScreen> createState() => _ManageEventsScreenState();
}

class _ManageEventsScreenState extends State<ManageEventsScreen> {
  final _search = TextEditingController();
  final Stream<List<EventModel>> _stream = EventService.instance.watchAll();

  EventPhase _tab = EventPhase.upcoming;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<EventModel> _filter(List<EventModel> all) {
    final q = _query.trim().toLowerCase();
    final list = all
        .where((e) => e.phase == _tab)
        .where((e) => q.isEmpty || e.title.toLowerCase().contains(q))
        .toList();
    // Completed: paling baru dulu. Lain: paling dekat dulu.
    if (_tab == EventPhase.completed) {
      list.sort((a, b) => b.startAt.compareTo(a.startAt));
    }
    return list;
  }

  void _openCreate() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateEventScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: 'Manage Events',
              trailing: SizedBox(
                height: 34,
                child: FilledButton.icon(
                  onPressed: _openCreate,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(LucideIcons.plus, size: 14),
                  label: Text(
                    'New',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildSearch(),
            const SizedBox(height: 10),
            _buildTabs(),
            const SizedBox(height: 14),
            Expanded(
              child: StreamBuilder<List<EventModel>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _message(
                      'Could not load events.\nCheck your connection and rules.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final events = _filter(snap.data!);
                  if (events.isEmpty) return _emptyState();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _EventCard(
                      event: events[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              EventDetailsScreen(eventId: events[i].id!),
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

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: SizedBox(
        height: 40,
        child: TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search',
            hintStyle: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 16,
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
    );
  }

  Widget _buildTabs() {
    const tabs = [
      (EventPhase.upcoming, 'Upcoming'),
      (EventPhase.today, 'Today'),
      (EventPhase.completed, 'Completed'),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = tab.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == tab.$1
                        ? const Color(0xFFD9D9D9)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tab.$2,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final text = _query.isNotEmpty
        ? 'No events match "$_query".'
        : switch (_tab) {
      EventPhase.upcoming =>
      'No upcoming events yet.\nTap New to create one.',
      EventPhase.today => 'No events today.',
      EventPhase.completed => 'No completed events yet.',
    };
    return _message(text);
  }

  Widget _message(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.calendarX,
              size: 40,
              color: AppColors.muted,
            ),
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

class _EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;

  const _EventCard({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final capacityText = event.capacity > 0
        ? '${event.registeredCount}/${event.capacity}'
        : '${event.registeredCount}';
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 18),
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
                      width: 106,
                      height: 80,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _meta(LucideIcons.calendarDays, Fmt.date(event.startAt)),
                        const SizedBox(height: 3),
                        _meta(LucideIcons.users, capacityText),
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

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 12, color: AppColors.ink),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}