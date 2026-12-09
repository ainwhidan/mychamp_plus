import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/announcement_model.dart';
import '../services/announcement_service.dart';
import '../services/event_service.dart';
import '../widgets/app_menu.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';
import 'create_announcement_screen.dart';

enum _AnnTab { active, past }

enum _AnnAction { edit, pin, delete }

/// Admin: senarai announcement mengikut Active dan Past.
/// Draft dipaparkan dalam Active dengan badge Draft.
class ManageAnnouncementsScreen extends StatefulWidget {
  const ManageAnnouncementsScreen({super.key});

  @override
  State<ManageAnnouncementsScreen> createState() =>
      _ManageAnnouncementsScreenState();
}

class _ManageAnnouncementsScreenState extends State<ManageAnnouncementsScreen> {
  final _search = TextEditingController();
  final Stream<List<AnnouncementModel>> _stream =
  AnnouncementService.instance.watchAll();

  _AnnTab _tab = _AnnTab.active;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _inTab(AnnouncementModel a) => switch (_tab) {
    _AnnTab.active => !a.isPublished || !a.isExpired,
    _AnnTab.past => a.isPublished && a.isExpired,
  };

  List<AnnouncementModel> _filter(List<AnnouncementModel> all) {
    final q = _query.trim().toLowerCase();
    return all
        .where(_inTab)
        .where((a) => q.isEmpty || a.title.toLowerCase().contains(q))
        .toList();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _onAction(_AnnAction action, AnnouncementModel a) async {
    try {
      switch (action) {
        case _AnnAction.edit:
          _open(CreateAnnouncementScreen(existing: a));
        case _AnnAction.pin:
          await AnnouncementService.instance.setPinned(a.id!, !a.pinned);
          _toast(a.pinned ? 'Unpinned.' : 'Pinned to top.');
        case _AnnAction.delete:
          final ok = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(
                'Delete announcement?',
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Text(
                '"${a.title}" will be removed for all students.',
                style: GoogleFonts.inter(fontSize: 13, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.badgePrivate,
                  ),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );
          if (ok != true) return;
          await AnnouncementService.instance.delete(a.id!);
          _toast('Announcement deleted.');
      }
    } on EventException catch (e) {
      _toast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            AdminHeader(
              title: 'Announcements',
              trailing: SizedBox(
                height: 34,
                child: FilledButton.icon(
                  onPressed: () => _open(const CreateAnnouncementScreen()),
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
              child: StreamBuilder<List<AnnouncementModel>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _message(
                      'Could not load announcements.\nCheck your connection and rules.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = _filter(snap.data!);
                  if (list.isEmpty) return _emptyState();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _AnnouncementCard(
                      announcement: list[i],
                      onTap: () =>
                          _open(CreateAnnouncementScreen(existing: list[i])),
                      onAction: (action) => _onAction(action, list[i]),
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
      (_AnnTab.active, 'Active'),
      (_AnnTab.past, 'Past'),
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
        ? 'No announcements match "$_query".'
        : switch (_tab) {
      _AnnTab.active =>
      'No active announcements yet.\nTap New to create one.',
      _AnnTab.past => 'No past announcements yet.',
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
              LucideIcons.megaphone,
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

class _AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final VoidCallback onTap;
  final ValueChanged<_AnnAction> onAction;

  const _AnnouncementCard({
    required this.announcement,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final posted = a.publishedAt ?? a.createdAt;
    final dateText = a.startAt != null
        ? Fmt.date(a.startAt!)
        : posted != null
        ? 'Posted ${Fmt.date(posted)}'
        : 'No date';

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _statusBadge(a),
                  AppMenuButton<_AnnAction>(
                    icon: LucideIcons.ellipsisVertical,
                    onSelected: onAction,
                    items: [
                      const AppMenuItem(
                        value: _AnnAction.edit,
                        icon: LucideIcons.pencil,
                        label: 'Edit',
                      ),
                      AppMenuItem(
                        value: _AnnAction.pin,
                        icon: a.pinned ? LucideIcons.pinOff : LucideIcons.pin,
                        label: a.pinned ? 'Unpin' : 'Pin to Top',
                      ),
                      const AppMenuItem(
                        value: _AnnAction.delete,
                        icon: LucideIcons.trash2,
                        label: 'Delete',
                        color: AppColors.badgePrivate,
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: a.posterBase64 == null
                          ? Container(
                        width: 106,
                        height: 80,
                        color: Colors.white,
                        child: const Icon(
                          LucideIcons.megaphone,
                          size: 26,
                          color: AppColors.muted,
                        ),
                      )
                          : Base64Image(
                        data: a.posterBase64,
                        width: 106,
                        height: 80,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (a.pinned) ...[
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    LucideIcons.pin,
                                    size: 12,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  a.title,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _meta(LucideIcons.calendarDays, dateText),
                          if (a.venue != null) ...[
                            const SizedBox(height: 3),
                            _meta(LucideIcons.mapPin, a.venue!),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(AnnouncementModel a) {
    final (String label, Color color) = !a.isPublished
        ? ('Draft', const Color(0xFF9E9E9E))
        : a.isExpired
        ? ('Ended', const Color(0xFF9E9E9E))
        : ('Published', AppColors.badgeOpen);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 12, color: AppColors.ink),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}