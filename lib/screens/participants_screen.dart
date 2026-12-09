import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../services/payment_service.dart';
import '../widgets/admin_event_widgets.dart';
import '../widgets/event_widgets.dart';

/// Senarai peserta yang dah disahkan dan status kehadiran mereka.
class ParticipantsScreen extends StatefulWidget {
  final EventModel event;
  const ParticipantsScreen({super.key, required this.event});

  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  late final Stream<List<RegistrationModel>> _stream =
  PaymentService.instance.watchEventRegistrations(widget.event.id!);
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Present kalau dah check in. Absent bila masa check-in dah tutup.
  /// Sebelum tu, status "Not Yet".
  (String, Color) _attendance(RegistrationModel r) {
    if (r.isCheckedIn) return ('Present', AppColors.badgeOpen);
    if (DateTime.now().isAfter(widget.event.checkInCloseAt)) {
      return ('Absent', const Color(0xFF8E8E93));
    }
    return ('Not Yet', const Color(0xFFB0B0B5));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: StreamBuilder<List<RegistrationModel>>(
          stream: _stream,
          builder: (context, snap) {
            // Peserta = registration yang disahkan sahaja (bukan pending atau rejected)
            final participants = (snap.data ?? const <RegistrationModel>[])
                .where((r) => r.status == RegistrationStatus.registered)
                .toList();
            final checkedIn = participants.where((r) => r.isCheckedIn).length;
            final q = _query.trim().toLowerCase();
            final list = participants
                .where((r) =>
            q.isEmpty ||
                r.studentName.toLowerCase().contains(q) ||
                r.matricNo.toLowerCase().contains(q))
                .toList();

            return Column(
              children: [
                const AdminHeader(title: 'Participants & Attendance'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: EventTitleCard(event: widget.event),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StatBox(
                      value: '${participants.length}',
                      label: 'Registered',
                    ),
                    const SizedBox(width: 10),
                    StatBox(value: '$checkedIn', label: 'Checked In'),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: StudentSearchField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    onClear: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
                ),
                const SizedBox(height: 22),
                Expanded(child: _body(snap, list)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(
      AsyncSnapshot<List<RegistrationModel>> snap,
      List<RegistrationModel> list,
      ) {
    if (snap.hasError) {
      return const AdminEmptyMessage(
        icon: LucideIcons.wifiOff,
        text: 'Could not load participants.',
      );
    }
    if (!snap.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (list.isEmpty) {
      return AdminEmptyMessage(
        icon: LucideIcons.users,
        text: _query.isEmpty
            ? 'No registered participants yet.'
            : 'No students match "$_query".',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = list[i];
        final (label, color) = _attendance(r);
        return StudentStatusTile(
          name: r.studentName,
          matricNo: r.matricNo,
          status: label,
          statusColor: color,
        );
      },
    );
  }
}