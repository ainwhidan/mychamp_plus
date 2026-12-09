import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/registration_model.dart';
import '../services/event_service.dart';
import '../services/payment_service.dart';
import '../widgets/app_menu.dart';
import '../widgets/base64_image.dart';
import '../widgets/event_widgets.dart';

class ManagePaymentScreen extends StatefulWidget {
  /// Kalau diberi, tunjuk bayaran untuk satu event sahaja.
  final String? eventId;
  final String? eventTitle;

  const ManagePaymentScreen({super.key, this.eventId, this.eventTitle});

  @override
  State<ManagePaymentScreen> createState() => _ManagePaymentScreenState();
}

class _ManagePaymentScreenState extends State<ManagePaymentScreen> {
  late final Stream<List<RegistrationModel>> _stream =
  PaymentService.instance.watchPaidRegistrations(eventId: widget.eventId);
  final _search = TextEditingController();

  RegistrationStatus _tab = RegistrationStatus.pending;
  String _query = '';
  final Set<String> _busy = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<RegistrationModel> _filter(List<RegistrationModel> all) {
    final q = _query.trim().toLowerCase();
    return all.where((r) => r.status == _tab).where((r) {
      if (q.isEmpty) return true;
      return r.eventTitle.toLowerCase().contains(q) ||
          r.studentName.toLowerCase().contains(q) ||
          r.matricNo.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _change(RegistrationModel reg, RegistrationStatus status) async {
    if (status == RegistrationStatus.rejected) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reject payment?'),
          content: Text(
            '${reg.studentName} will lose their slot for "${reg.eventTitle}".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Reject'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy.add(reg.id));
    try {
      await PaymentService.instance.updateStatus(reg, status);
      if (mounted) {
        _toast(
          status == RegistrationStatus.registered
              ? 'Payment approved for ${reg.studentName}.'
              : status == RegistrationStatus.rejected
              ? 'Payment rejected.'
              : 'Moved back to pending.',
        );
      }
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(reg.id));
    }
  }

  void _viewReceipt(RegistrationModel reg) {
    final receipt = reg.receiptBase64;
    if (receipt == null || receipt.isEmpty) {
      _toast('No receipt was uploaded.');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerScreen(
          title: 'Receipt: ${reg.studentName}',
          data: receipt,
        ),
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
            final pendingCount =
                all.where((r) => r.status == RegistrationStatus.pending).length;

            return Column(
              children: [
                const AdminHeader(title: 'Manage Payment'),
                if (widget.eventTitle != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 8),
                    child: Text(
                      widget.eventTitle!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                _tabs(pendingCount),
                const SizedBox(height: 12),
                _searchField(),
                const SizedBox(height: 18),
                Expanded(child: _list(snap)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(AsyncSnapshot<List<RegistrationModel>> snap) {
    if (snap.hasError) {
      return _message(
        LucideIcons.wifiOff,
        'Could not load payments.\nCheck your connection and rules.',
      );
    }
    if (!snap.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.navy),
      );
    }
    final list = _filter(snap.data!);
    if (list.isEmpty) {
      final text = _query.isNotEmpty
          ? 'No payments match "$_query".'
          : switch (_tab) {
        RegistrationStatus.pending => 'No payments waiting for review.',
        RegistrationStatus.registered => 'No verified payments yet.',
        RegistrationStatus.rejected => 'No rejected payments.',
        RegistrationStatus.revoked => 'No revoked registrations.',
      };
      return _message(LucideIcons.receipt, text);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _PaymentCard(
        reg: list[i],
        busy: _busy.contains(list[i].id),
        onReceipt: () => _viewReceipt(list[i]),
        onChange: (status) => _change(list[i], status),
      ),
    );
  }

  Widget _tabs(int pendingCount) {
    const tabs = [
      (RegistrationStatus.pending, 'Pending'),
      (RegistrationStatus.registered, 'Verified'),
      (RegistrationStatus.rejected, 'Rejected'),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
                  height: 34,
                  decoration: BoxDecoration(
                    color: _tab == tab.$1
                        ? const Color(0xFFD9D9D9)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Text(
                        tab.$2,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (tab.$1 == RegistrationStatus.pending &&
                          pendingCount > 0)
                        Positioned(
                          top: 2,
                          right: 14,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 16),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            height: 14,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE05A5A),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              pendingCount > 99 ? '99+' : '$pendingCount',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: SizedBox(
        height: 42,
        child: TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          style: GoogleFonts.inter(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search event or student...',
            hintStyle: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 17,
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

  Widget _message(IconData icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.muted),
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

class _PaymentCard extends StatelessWidget {
  final RegistrationModel reg;
  final bool busy;
  final VoidCallback onReceipt;
  final ValueChanged<RegistrationStatus> onChange;

  const _PaymentCard({
    required this.reg,
    required this.busy,
    required this.onReceipt,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 18, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reg.eventTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '${reg.studentName} ${reg.matricNo}',
            style: GoogleFonts.inter(fontSize: 11.5),
          ),
          const SizedBox(height: 2),
          Text(
            '${Fmt.money(reg.fee)}  ·  Event on ${Fmt.dateCompact(reg.eventStartAt)}',
            style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 20),
                child: _receiptButton(),
              ),
              const Spacer(),
              busy
                  ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.navy,
                  ),
                ),
              )
                  : _statusMenu(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _receiptButton() {
    final hasReceipt = (reg.receiptBase64 ?? '').isNotEmpty;
    return InkWell(
      onTap: onReceipt,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 116,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFC4C4C4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.folder,
              size: 13,
              color: hasReceipt ? AppColors.ink : AppColors.muted,
            ),
            const SizedBox(width: 10),
            Text(
              hasReceipt ? 'Receipt' : 'No receipt',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: hasReceipt ? AppColors.ink : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(RegistrationStatus s) => switch (s) {
    RegistrationStatus.pending => 'Pending',
    RegistrationStatus.registered => 'Approved',
    RegistrationStatus.rejected => 'Rejected',
    RegistrationStatus.revoked => 'Revoked',
  };

  Color _color(RegistrationStatus s) => switch (s) {
    RegistrationStatus.pending => const Color(0xFF8E8E93),
    RegistrationStatus.registered => AppColors.badgeOpen,
    RegistrationStatus.rejected => AppColors.badgePrivate,
    RegistrationStatus.revoked => const Color(0xFF5A5A5A),
  };

  Widget _statusMenu() {
    // Revoked hanya boleh dibuat dari Student Details, dan tak boleh diubah
    final options = RegistrationStatus.values.where(
          (s) => s != reg.status && s != RegistrationStatus.revoked,
    );
    return AppMenuButton<RegistrationStatus>(
      onSelected: onChange,
      items: [
        for (final s in options)
          AppMenuItem(
            value: s,
            icon: switch (s) {
              RegistrationStatus.registered => LucideIcons.circleCheck,
              RegistrationStatus.rejected => LucideIcons.circleX,
              _ => LucideIcons.clock,
            },
            label: s == RegistrationStatus.pending
                ? 'Move to Pending'
                : _label(s),
            color: _color(s),
          ),
      ],
      child: Container(
        width: 124,
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _color(reg.status),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _label(reg.status),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const Icon(LucideIcons.chevronDown, size: 15, color: Colors.white),
          ],
        ),
      ),
    );
  }
}