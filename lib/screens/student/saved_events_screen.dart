import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/student_widgets.dart';
import 'student_event_details_screen.dart';

class SavedEventsScreen extends StatefulWidget {
  final VoidCallback onBack;
  const SavedEventsScreen({super.key, required this.onBack});

  @override
  State<SavedEventsScreen> createState() => _SavedEventsScreenState();
}

class _SavedEventsScreenState extends State<SavedEventsScreen> {
  final Stream<List<EventModel>> _saved =
      StudentService.instance.watchSavedEvents();

  Future<void> _unsave(EventModel e) async {
    try {
      await StudentService.instance.setSaved(e.id!, false);
    } on EventException catch (err) {
      if (mounted) showToast(context, err.message);
    }
  }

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
                Text(
                  'Saved Events',
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<EventModel>>(
              stream: _saved,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const EmptyMessage(
                    icon: LucideIcons.wifiOff,
                    text: 'Could not load saved events.',
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.navy),
                  );
                }
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyMessage(
                    icon: LucideIcons.heart,
                    text: 'You have no saved events yet.\n'
                        'Tap the heart on an event to save it.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => StudentEventCard(
                    event: list[i],
                    saved: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            StudentEventDetailsScreen(eventId: list[i].id!),
                      ),
                    ),
                    onToggleSaved: () => _unsave(list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
