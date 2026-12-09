import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';
import 'create_event_screen.dart';
import 'event_payment_record_screen.dart';
import 'participants_screen.dart';
import 'event_qr_screen.dart';
import '../widgets/app_menu.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;
  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  late final Stream<EventModel?> _stream =
  EventService.instance.watchOne(widget.eventId);
  bool _expanded = false;
  bool _deleting = false;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _edit(EventModel event) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateEventScreen(existing: event)),
    );
  }

  Future<void> _delete(EventModel event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text(
          '"${event.title}" will be removed permanently. '
              'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await EventService.instance.delete(event);
      if (!mounted) return;
      _toast('Event deleted.');
      Navigator.pop(context);
    } on EventException catch (e) {
      if (mounted) {
        setState(() => _deleting = false);
        _toast(e.message);
      }
    }
  }

  void _viewImage(String title, String? data) {
    if (data == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerScreen(title: title, data: data),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: StreamBuilder<EventModel?>(
          stream: _stream,
          builder: (context, snap) {
            final event = snap.data;
            return Column(
              children: [
                AdminHeader(
                  title: 'Event Details',
                  trailing: event == null || _deleting
                      ? null
                      : _menu(event),
                ),
                Expanded(child: _body(snap, event)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(AsyncSnapshot<EventModel?> snap, EventModel? event) {
    if (_deleting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (snap.hasError) {
      return const Center(child: Text('Could not load this event.'));
    }
    if (snap.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (event == null) {
      return const Center(child: Text('This event no longer exists.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
      children: [
        _titleCard(event),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 6,
          runSpacing: 6,
          children: detailBadges(event),
        ),
        const SizedBox(height: 10),
        if (event.isPrivate && event.inviteCode != null) ...[
          _inviteCard(event),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            children: [
              EventInfoRow(
                icon: LucideIcons.calendarDays,
                label: 'Date',
                value: Fmt.dateShort(event.startAt),
              ),
              EventInfoRow(
                icon: LucideIcons.clock,
                label: 'Time',
                value:
                '${Fmt.time(event.startAt)} - ${Fmt.time(event.endAt)}',
              ),
              EventInfoRow(
                icon: LucideIcons.mapPin,
                label: 'Venue',
                value: event.venue.isEmpty ? '-' : event.venue,
              ),
              EventInfoRow(
                icon: LucideIcons.award,
                label: 'MyChamp Points',
                value: '${event.points} pts',
              ),
              EventInfoRow(
                icon: LucideIcons.paperclip,
                label: 'Attachments',
                showDivider: false,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _attachment(
                      'Event Poster',
                      event.posterBase64,
                    ),
                    if (event.isPaid)
                      _attachment('Bank QR', event.bankQrBase64),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: _actionTile(
                LucideIcons.wallet,
                'Payment',
                    () => event.isPaid
                    ? Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventPaymentRecordScreen(event: event),
                  ),
                )
                    : _toast('This event is free, no payment records.'),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: _actionTile(
                LucideIcons.scanLine,
                'MyChamp\nPoint',
                    () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventQrScreen(event: event),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: _actionTile(
                LucideIcons.users,
                'Participants',
                    () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ParticipantsScreen(event: event),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _inviteCard(EventModel event) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.badgePrivate.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.lock, size: 20, color: AppColors.badgePrivate),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invite Code',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  event.inviteCode!,
                  style: GoogleFonts.robotoMono(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3,
                  ),
                ),
                if (event.isDraft)
                  Text(
                    'Students can use this code after you publish.',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text: EventService.instance.inviteMessage(event),
                ),
              );
              _toast('Invite copied. Paste it in your class group.');
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.navy),
            icon: const Icon(LucideIcons.copy, size: 16),
            label: const Text('Copy invite'),
          ),
        ],
      ),
    );
  }

  Widget _menu(EventModel event) {
    return AppMenuButton<String>(
      icon: LucideIcons.ellipsis,
      onSelected: (value) {
        if (value == 'edit') _edit(event);
        if (value == 'delete') _delete(event);
      },
      items: const [
        AppMenuItem(
          value: 'edit',
          icon: LucideIcons.pencil,
          label: 'Edit Event',
        ),
        AppMenuItem(
          value: 'delete',
          icon: LucideIcons.trash2,
          label: 'Delete Event',
          color: AppColors.badgePrivate,
        ),
      ],
    );
  }

  Widget _titleCard(EventModel event) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 16, 18, 14),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                maxLines: _expanded ? null : 2,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Fmt.date(event.startAt).replaceFirstMapped(
                        RegExp(r' (\w{3})\w* '),
                            (m) => ' ${m[1]} ',
                      ),
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6E6A4A),
                      ),
                    ),
                  ),
                  Icon(
                    _expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 18,
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: 12),
                if (event.category.isNotEmpty)
                  Text(
                    event.category,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  event.description.isEmpty
                      ? 'No description yet.'
                      : event.description,
                  style: GoogleFonts.inter(fontSize: 12.5, height: 1.45),
                ),
                const SizedBox(height: 8),
                Text(
                  'Participants: ${event.registeredCount}/${event.capacity}'
                      '   |   ${event.isPaid ? Fmt.money(event.fee) : 'Free'}',
                  style: GoogleFonts.inter(fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachment(String label, String? data) {
    final available = data != null && data.isNotEmpty;
    return InkWell(
      onTap: available
          ? () => _viewImage(label, data)
          : () => _toast('$label has not been uploaded.'),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 86,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFC4C4C4)),
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.folder,
              size: 10,
              color: available ? AppColors.ink : AppColors.muted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  color: available ? AppColors.ink : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 70,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppColors.ink),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}