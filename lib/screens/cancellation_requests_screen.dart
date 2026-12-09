import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../services/cancellation_service.dart';
import '../services/event_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/student_admin_widgets.dart';
import 'student_details_screen.dart';

/// Admin: semak permintaan batal pendaftaran dari student.
class CancellationRequestsScreen extends StatefulWidget {
  const CancellationRequestsScreen({super.key});

  @override
  State<CancellationRequestsScreen> createState() =>
      _CancellationRequestsScreenState();
}

class _CancellationRequestsScreenState
    extends State<CancellationRequestsScreen> {
  CancellationStatus _tab = CancellationStatus.pending;

  late final Map<CancellationStatus, Stream<List<CancellationRequest>>>
  _streams = {
    for (final s in CancellationStatus.values)
      s: CancellationService.instance.watchByStatus(s),
  };

  String _label(CancellationStatus s) => switch (s) {
    CancellationStatus.pending => 'Pending',
    CancellationStatus.approved => 'Approved',
    CancellationStatus.declined => 'Declined',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Cancellation Requests'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  for (final s in CancellationStatus.values) ...[
                    Expanded(child: _tabButton(s)),
                    if (s != CancellationStatus.values.last)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<CancellationRequest>>(
                // Key supaya StreamBuilder bertukar stream bila tab bertukar
                key: ValueKey(_tab),
                stream: _streams[_tab],
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _empty('Could not load requests.');
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = snap.data!;
                  if (list.isEmpty) {
                    return _empty('No ${_label(_tab).toLowerCase()} requests.');
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _RequestCard(request: list[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(CancellationStatus s) {
    final selected = _tab == s;
    return GestureDetector(
      onTap: () => setState(() => _tab = s),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.black : AppColors.fieldBorder,
          ),
        ),
        child: Text(
          _label(s),
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _empty(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
      ),
    ),
  );
}

class _RequestCard extends StatefulWidget {
  final CancellationRequest request;
  const _RequestCard({required this.request});

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _busy = false;

  CancellationRequest get _r => widget.request;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approve() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Approve cancellation?',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'The registration of ${_r.studentName} for ${_r.eventTitle} will be '
              'revoked and the slot released. ${_r.isPaid ? 'After transferring '
              'the refund, mark it in the Approved tab. ' : ''}This cannot be '
              'undone.',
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
            style: TextButton.styleFrom(foregroundColor: AppColors.navy),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await CancellationService.instance.approve(_r);
      _toast('Approved. The student has been notified.');
    } on EventException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markRefunded() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Mark as refunded?',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Confirm that you have transferred the refund to ${_r.studentName}. '
              'The bank details will be deleted and the student will be notified.',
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
            style: TextButton.styleFrom(foregroundColor: AppColors.navy),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await CancellationService.instance.markRefunded(_r);
      _toast('Refund recorded. The student has been notified.');
    } on EventException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String text, String what) async {
    await Clipboard.setData(ClipboardData(text: text));
    _toast('$what copied.');
  }

  Widget _refundBank(RefundBank bank) {
    Widget row(String label, String value, {bool copy = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (copy)
            InkWell(
              onTap: () => _copy(value, label),
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.copy,
                  size: 16,
                  color: AppColors.link,
                ),
              ),
            ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Column(
        children: [
          row('Bank', bank.bankName),
          row('Account holder', bank.holderName, copy: true),
          row('Account no.', bank.accountNumber, copy: true),
        ],
      ),
    );
  }

  Future<void> _decline() async {
    final declined = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.adminBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DeclineSheet(request: _r),
    );
    if (declined == true) _toast('Declined. The student has been notified.');
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StudentDetailsScreen(uid: r.uid),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.studentName,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        r.matricNo,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          InfoLine(
            label: 'Event',
            value: '${r.eventTitle}\n${Fmt.date(r.eventStartAt)}, '
                '${Fmt.time(r.eventStartAt)}',
          ),
          if (r.isPaid)
            InfoLine(
              label: 'Refund',
              value: switch (r.refundStatus) {
                RefundStatus.pending => 'Waiting for transfer',
                RefundStatus.refunded => r.refundedAt == null
                    ? 'Refunded'
                    : 'Refunded on ${Fmt.dateCompact(r.refundedAt!)}',
                RefundStatus.none => 'Paid event, refund on approval',
              },
              valueColor: r.refundStatus == RefundStatus.refunded
                  ? AppColors.badgeOpen
                  : null,
            ),
          if (r.refundBank != null) _refundBank(r.refundBank!),
          InfoLine(label: 'Reason', value: r.reason),
          if (r.createdAt != null)
            InfoLine(label: 'Submitted', value: Fmt.timeAgo(r.createdAt!)),
          if (r.status == CancellationStatus.declined &&
              (r.adminNote ?? '').isNotEmpty)
            InfoLine(
              label: 'Your note',
              value: r.adminNote!,
              valueColor: AppColors.badgePrivate,
            ),
          if (r.refundStatus == RefundStatus.pending) ...[
            const SizedBox(height: 12),
            BlackPillButton(
              label: 'Mark as Refunded',
              loading: _busy,
              onPressed: _markRefunded,
            ),
          ],
          if (r.status == CancellationStatus.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinePillButton(
                    label: 'Decline',
                    onPressed: _busy ? null : _decline,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BlackPillButton(
                    label: 'Approve',
                    loading: _busy,
                    onPressed: _approve,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DeclineSheet extends StatefulWidget {
  final CancellationRequest request;
  const _DeclineSheet({required this.request});

  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<_DeclineSheet> {
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await CancellationService.instance.decline(widget.request, _note.text);
      if (mounted) Navigator.pop(context, true);
    } on EventException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Decline Request',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'The registration stays active. The student will see your note.',
              style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ReasonField(
              controller: _note,
              hint: 'Explain why the request is declined',
              suggestions: const [
                'Event is too close to cancel',
                'Reason not valid for cancellation',
              ],
            ),
            const SizedBox(height: 8),
            BlackPillButton(
              label: 'Decline Request',
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}