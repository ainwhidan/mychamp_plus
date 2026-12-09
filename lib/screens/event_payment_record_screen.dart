import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../services/payment_service.dart';
import '../widgets/admin_event_widgets.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';

/// Rekod bayaran untuk satu event. Tekan nama student untuk tengok resit.
/// Untuk approve atau reject, admin guna Manage Payment di dashboard.
class EventPaymentRecordScreen extends StatefulWidget {
  final EventModel event;
  const EventPaymentRecordScreen({super.key, required this.event});

  @override
  State<EventPaymentRecordScreen> createState() =>
      _EventPaymentRecordScreenState();
}

class _EventPaymentRecordScreenState extends State<EventPaymentRecordScreen> {
  late final Stream<List<RegistrationModel>> _stream = PaymentService.instance
      .watchPaidRegistrations(eventId: widget.event.id);
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  (String, Color) _status(RegistrationStatus s) => switch (s) {
    RegistrationStatus.registered => ('Verified', AppColors.badgeOpen),
    RegistrationStatus.pending => ('Pending', const Color(0xFFB8862F)),
    RegistrationStatus.rejected => ('Rejected', AppColors.badgePrivate),
    RegistrationStatus.revoked => ('Revoked', const Color(0xFF5A5A5A)),
  };

  void _viewReceipt(RegistrationModel r) {
    final receipt = r.receiptBase64;
    if (receipt == null || receipt.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No receipt was uploaded.')));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ImageViewerScreen(title: 'Receipt: ${r.studentName}', data: receipt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: StreamBuilder<List<RegistrationModel>>(
          stream: _stream,
          builder: (context, snap) {
            final all = snap.data ?? const <RegistrationModel>[];
            final verified = all
                .where((r) => r.status == RegistrationStatus.registered)
                .length;
            final rejected = all
                .where((r) => r.status == RegistrationStatus.rejected)
                .length;
            final q = _query.trim().toLowerCase();
            final list = all
                .where((r) =>
            q.isEmpty ||
                r.studentName.toLowerCase().contains(q) ||
                r.matricNo.toLowerCase().contains(q))
                .toList();

            return Column(
              children: [
                const AdminHeader(title: 'Payment Record'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: EventTitleCard(event: widget.event),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StatBox(value: '$verified', label: 'Verified'),
                    const SizedBox(width: 10),
                    StatBox(value: '$rejected', label: 'Rejected'),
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
                Expanded(
                  child: _body(snap, list),
                ),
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
        text: 'Could not load payment records.',
      );
    }
    if (!snap.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    if (list.isEmpty) {
      return AdminEmptyMessage(
        icon: LucideIcons.receipt,
        text: _query.isEmpty
            ? 'No payments for this event yet.'
            : 'No students match "$_query".',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = list[i];
        final (label, color) = _status(r.status);
        return StudentStatusTile(
          name: r.studentName,
          matricNo: r.matricNo,
          status: label,
          statusColor: color,
          onTap: () => _viewReceipt(r),
        );
      },
    );
  }
}