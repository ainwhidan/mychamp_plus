import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../models/registration_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/base64_image.dart';
import '../../widgets/student_widgets.dart';
import 'register_event_screen.dart';

class StudentEventDetailsScreen extends StatefulWidget {
  final String eventId;
  const StudentEventDetailsScreen({super.key, required this.eventId});

  @override
  State<StudentEventDetailsScreen> createState() =>
      _StudentEventDetailsScreenState();
}

class _StudentEventDetailsScreenState extends State<StudentEventDetailsScreen> {
  late final Stream<EventModel?> _event =
      EventService.instance.watchOne(widget.eventId);
  late final Stream<RegistrationModel?> _registration =
      StudentService.instance.watchRegistration(widget.eventId);
  final Stream<Set<String>> _savedIds = StudentService.instance.watchSavedIds();

  Future<void> _share(EventModel e) async {
    final text = '${e.title}\n'
        '${Fmt.dateShort(e.startAt)}, ${Fmt.time(e.startAt)} - ${Fmt.time(e.endAt)}\n'
        '${e.venue}\n'
        '${e.points} MyChamp points\n\n'
        'Find it in MyChamp+.';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showToast(context, 'Event details copied.');
  }

  Future<void> _toggleSaved(bool saved) async {
    try {
      await StudentService.instance.setSaved(widget.eventId, !saved);
      if (mounted) {
        showToast(context, saved ? 'Removed from Saved.' : 'Saved.');
      }
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  void _register(EventModel e) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RegisterEventScreen(event: e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: StreamBuilder<EventModel?>(
          stream: _event,
          builder: (context, snap) {
            final event = snap.data;
            return Column(
              children: [
                _header(event),
                Expanded(child: _body(snap, event)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(EventModel? event) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(LucideIcons.chevronLeft),
          ),
          Expanded(
            child: Text(
              'Event Details',
              style: GoogleFonts.inter(fontSize: 19, fontWeight: FontWeight.w600),
            ),
          ),
          if (event != null) ...[
            IconButton(
              onPressed: () => _share(event),
              icon: const Icon(LucideIcons.share2, size: 20),
            ),
            StreamBuilder<Set<String>>(
              stream: _savedIds,
              builder: (context, snap) {
                final saved = snap.data?.contains(widget.eventId) ?? false;
                return IconButton(
                  onPressed: () => _toggleSaved(saved),
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    size: 22,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _body(AsyncSnapshot<EventModel?> snap, EventModel? event) {
    if (snap.hasError) {
      return const EmptyMessage(
        icon: LucideIcons.calendarX,
        text: 'This event is not available.',
      );
    }
    if (snap.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (event == null || event.isDraft) {
      return const EmptyMessage(
        icon: LucideIcons.calendarX,
        text: 'This event is no longer available.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        WhiteCard(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: event.posterBase64 == null
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ImageViewerScreen(
                              title: 'Event Poster',
                              data: event.posterBase64!,
                            ),
                          ),
                        ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    color: const Color(0xFF2B2B2B),
                    height: 220,
                    width: double.infinity,
                    child: Base64Image(
                      data: event.posterBase64,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (event.category.isNotEmpty)
                    ColorChip(label: event.category, background: AppColors.cream),
                  ColorChip(
                    label: event.isPaid ? Fmt.money(event.fee) : 'Free Event',
                    background: event.isPaid
                        ? const Color(0xFFF2D6D6)
                        : const Color(0xFFD6EBDD),
                  ),
                  ColorChip(
                    label: event.points > 0 ? '${event.points} pts' : 'No points',
                    background: const Color(0xFFDCE4F7),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _label('DETAILS'),
              _line('Date: ${Fmt.dateShort(event.startAt)}'),
              _line('Time: ${Fmt.time(event.startAt)} - ${Fmt.time(event.endAt)}'),
              const SizedBox(height: 14),
              _label('VENUE'),
              _line(event.venue),
              if (event.description.isNotEmpty) ...[
                const SizedBox(height: 14),
                _label('ABOUT'),
                Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Text(
                    event.description,
                    style: GoogleFonts.inter(fontSize: 12, height: 1.5),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              StreamBuilder<RegistrationModel?>(
                stream: _registration,
                builder: (context, regSnap) => _registerArea(
                  event,
                  regSnap.data,
                  regSnap.connectionState != ConnectionState.waiting,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _registerArea(EventModel e, RegistrationModel? reg, bool loaded) {
    String label;
    VoidCallback? action;
    String? note;

    final rejected = reg?.status == RegistrationStatus.rejected;

    if (!loaded) {
      label = 'Loading...';
    } else if (reg != null && !rejected) {
      switch (reg.status) {
        case RegistrationStatus.registered:
          label = 'Registered';
          note = 'You are registered. See it in My Participations.';
        case RegistrationStatus.revoked:
          label = 'Registration Revoked';
          note = 'Your registration was revoked by the organiser. '
              'You cannot register for this event again.';
        case RegistrationStatus.pending:
          label = 'Pending Verification';
          note = 'Your payment is being verified by the organiser.';
        case RegistrationStatus.rejected:
          label = 'Registration Rejected';
          note = 'Please contact the organiser for more details.';
      }
    } else if (!e.startAt.isAfter(DateTime.now())) {
      label = 'Registration Closed';
    } else if (e.isFull) {
      label = 'Event Full';
      note = 'Registration is no longer available.';
    } else {
      label = rejected ? 'Register Again' : 'Register Event';
      action = () => _register(e);
      if (rejected) {
        note = 'Your previous payment was rejected. You can register again.';
      }
    }

    return Column(
      children: [
        Center(
          child: SizedBox(
            width: 170,
            child: NavyButton(label: label, onPressed: action, height: 38),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 8),
          Text(
            note,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700),
        ),
      );

  Widget _line(String text) => Padding(
        padding: const EdgeInsets.only(left: 14, bottom: 4),
        child: Text(text, style: GoogleFonts.inter(fontSize: 12)),
      );
}
