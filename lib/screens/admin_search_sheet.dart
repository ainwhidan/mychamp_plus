import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import 'event_details_screen.dart';
import 'student_details_screen.dart';

/// Pop up carian admin: cari event (tajuk, venue, kategori) dan student
/// (nama, no. matrik, email). Data dimuat sekali, kemudian ditapis dalam app.
Future<void> showAdminSearch(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.adminBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: _AdminSearchSheet(),
    ),
  );
}

class _StudentResult {
  final String uid;
  final String name;
  final String email;
  final int points;
  final String? photoUrl;

  const _StudentResult({
    required this.uid,
    required this.name,
    required this.email,
    required this.points,
    this.photoUrl,
  });

  String get matricNo => email.split('@').first.toUpperCase();
}

class _AdminSearchSheet extends StatefulWidget {
  const _AdminSearchSheet();

  @override
  State<_AdminSearchSheet> createState() => _AdminSearchSheetState();
}

class _AdminSearchSheetState extends State<_AdminSearchSheet> {
  final _controller = TextEditingController();
  late final Future<(List<EventModel>, List<_StudentResult>)> _data = _load();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<(List<EventModel>, List<_StudentResult>)> _load() async {
    final db = FirebaseFirestore.instance;
    final results = await Future.wait([
      db.collection('events').get(),
      db.collection('users').where('role', isEqualTo: 'student').get(),
    ]);
    final events = results[0].docs.map(EventModel.fromDoc).toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
    final students = results[1].docs.map((d) {
      final data = d.data();
      final email = (data['email'] as String?) ?? '';
      return _StudentResult(
        uid: d.id,
        name: (data['name'] as String?) ?? email.split('@').first,
        email: email,
        points: (data['points'] as num?)?.toInt() ?? 0,
        photoUrl: data['photoUrl'] as String?,
      );
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return (events, students);
  }

  void _openEvent(EventModel e) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: e.id!)),
    );
  }

  void _openStudent(_StudentResult s) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(builder: (_) => StudentDetailsScreen(uid: s.uid)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFB0B0B0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Search',
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(LucideIcons.x, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              style: GoogleFonts.inter(fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Search events or students',
                hintStyle: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.muted,
                ),
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: 18,
                  color: AppColors.muted,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                  onPressed: () {
                    _controller.clear();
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
          const SizedBox(height: 14),
          Expanded(
            child: FutureBuilder<(List<EventModel>, List<_StudentResult>)>(
              future: _data,
              builder: (context, snap) {
                if (snap.hasError) {
                  return _message(
                    LucideIcons.wifiOff,
                    'Could not load data for search.',
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  );
                }
                return _results(snap.data!.$1, snap.data!.$2);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(List<EventModel> events, List<_StudentResult> students) {
    final q = _query.trim().toLowerCase();
    if (q.length < 2) {
      return _message(
        LucideIcons.search,
        'Type at least 2 characters.\n'
            'Search by event name, venue, category, student name, '
            'matric number or email.',
      );
    }

    final eventHits = events
        .where((e) =>
    e.title.toLowerCase().contains(q) ||
        e.venue.toLowerCase().contains(q) ||
        e.category.toLowerCase().contains(q))
        .take(20)
        .toList();
    final studentHits = students
        .where((s) =>
    s.name.toLowerCase().contains(q) ||
        s.email.toLowerCase().contains(q) ||
        s.matricNo.toLowerCase().contains(q))
        .take(20)
        .toList();

    if (eventHits.isEmpty && studentHits.isEmpty) {
      return _message(LucideIcons.searchX, 'No results for "$_query".');
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (eventHits.isNotEmpty) ...[
          _sectionTitle('Events', eventHits.length),
          for (final e in eventHits) ...[
            _ResultTile(
              icon: LucideIcons.calendarDays,
              title: e.title,
              subtitle: '${Fmt.dateCompact(e.startAt)}  ·  '
                  '${e.registeredCount}/${e.capacity} registered',
              trailing: e.isDraft ? 'Draft' : (e.isPrivate ? 'Private' : null),
              onTap: () => _openEvent(e),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
        ],
        if (studentHits.isNotEmpty) ...[
          _sectionTitle('Students', studentHits.length),
          for (final s in studentHits) ...[
            _ResultTile(
              icon: LucideIcons.graduationCap,
              title: s.name,
              subtitle: '${s.matricNo}  ·  ${s.points} pts',
              onTap: () => _openStudent(s),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _sectionTitle(String text, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(
      '$text ($count)',
      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );
}

class _ResultTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback onTap;

  const _ResultTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 19, color: AppColors.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: trailing == 'Draft'
                        ? const Color(0xFFB8862F)
                        : AppColors.badgePrivate,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    trailing!,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              const Icon(LucideIcons.chevronRight, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _message(IconData icon, String text) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: AppColors.muted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}