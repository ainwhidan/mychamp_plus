import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/student_widgets.dart';
import 'join_code_sheet.dart';
import 'student_event_details_screen.dart';

class BrowseEventsScreen extends StatefulWidget {
  final VoidCallback onBack;
  const BrowseEventsScreen({super.key, required this.onBack});

  @override
  State<BrowseEventsScreen> createState() => _BrowseEventsScreenState();
}

class _BrowseEventsScreenState extends State<BrowseEventsScreen> {
  static final RegExp _codePattern = RegExp(r'^[A-Za-z0-9]{6}$');

  final _search = TextEditingController();
  final Stream<List<EventModel>> _events =
      EventService.instance.watchPublicEvents();
  final Stream<Set<String>> _savedIds = StudentService.instance.watchSavedIds();

  bool _todayTab = false;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<EventModel> _filter(List<EventModel> all) {
    final q = _query.trim().toLowerCase();
    final wanted = _todayTab ? EventPhase.today : EventPhase.upcoming;
    return all
        .where((e) => e.phase == wanted)
        .where((e) => q.isEmpty || e.title.toLowerCase().contains(q))
        .toList();
  }

  void _openEvent(EventModel e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentEventDetailsScreen(eventId: e.id!),
      ),
    );
  }

  Future<void> _toggleSaved(String id, bool saved) async {
    try {
      await StudentService.instance.setSaved(id, !saved);
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  void _joinWithCode([String? code]) => showJoinCodeSheet(context, code);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
            child: Row(
              children: [
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                Expanded(
                  child: Text(
                    'Browse Events',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _joinWithCode,
                  style: TextButton.styleFrom(foregroundColor: AppColors.navy),
                  icon: const Icon(LucideIcons.key, size: 16),
                  label: Text(
                    'Join with Code',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _tabs(),
          const SizedBox(height: 10),
          _searchField(),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<Set<String>>(
              stream: _savedIds,
              builder: (context, savedSnap) {
                final saved = savedSnap.data ?? const <String>{};
                return StreamBuilder<List<EventModel>>(
                  stream: _events,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const EmptyMessage(
                        icon: LucideIcons.wifiOff,
                        text: 'Could not load events.\nCheck your connection.',
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.navy,
                        ),
                      );
                    }
                    final list = _filter(snap.data!);
                    if (list.isEmpty) return _empty();
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final e = list[i];
                        final isSaved = saved.contains(e.id);
                        return StudentEventCard(
                          event: e,
                          saved: isSaved,
                          onTap: () => _openEvent(e),
                          onToggleSaved: () => _toggleSaved(e.id!, isSaved),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    final q = _query.trim();
    if (_codePattern.hasMatch(q)) {
      return EmptyMessage(
        icon: LucideIcons.key,
        text: 'No events named "$q".\nIs this an invite code?',
        action: FilledButton.icon(
          onPressed: () => _joinWithCode(q.toUpperCase()),
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          icon: const Icon(LucideIcons.key, size: 16),
          label: Text('Join with code ${q.toUpperCase()}'),
        ),
      );
    }
    if (q.isNotEmpty) {
      return EmptyMessage(
        icon: LucideIcons.searchX,
        text: 'No events match "$q".',
      );
    }
    return EmptyMessage(
      icon: LucideIcons.calendarX,
      text: _todayTab
          ? 'No events happening today.'
          : 'No upcoming events yet.\nCheck back soon.',
    );
  }

  Widget _tabs() {
    Widget tab(String label, bool today) {
      final selected = _todayTab == today;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _todayTab = today),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFD9D9D9) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [tab('Today', true), tab('Upcoming', false)]),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: SizedBox(
        height: 38,
        child: TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search or enter invite code',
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
}
