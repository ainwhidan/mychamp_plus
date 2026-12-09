import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/registration_model.dart';
import '../../services/cancellation_service.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/settings_widgets.dart';
import '../../widgets/student_admin_widgets.dart';
import '../../widgets/student_widgets.dart';

/// Student: hantar permintaan batal pendaftaran dan lihat statusnya.
class RequestCancellationScreen extends StatefulWidget {
  const RequestCancellationScreen({super.key});

  @override
  State<RequestCancellationScreen> createState() =>
      _RequestCancellationScreenState();
}

class _RequestCancellationScreenState extends State<RequestCancellationScreen> {
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();
  final Stream<List<CancellationRequest>> _requests =
  CancellationService.instance.watchMine();

  final _reason = TextEditingController();
  final _holder = TextEditingController();
  final _account = TextEditingController();
  final _confirmAccount = TextEditingController();
  String? _selectedId;
  String? _bank;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    _holder.dispose();
    _account.dispose();
    _confirmAccount.dispose();
    super.dispose();
  }

  void _clearBank() {
    _bank = null;
    _holder.clear();
    _account.clear();
    _confirmAccount.clear();
  }

  Future<void> _submit(List<RegistrationModel> eligible) async {
    final reg = eligible.where((r) => r.id == _selectedId).firstOrNull;
    if (reg == null) {
      showToast(context, 'Please choose an event.');
      return;
    }
    if (reg.isPaid && _account.text != _confirmAccount.text) {
      showToast(context, 'Account numbers do not match.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Send request?',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'If approved, your registration for ${reg.eventTitle} will be '
              'cancelled and you cannot register for this event again.',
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
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await CancellationService.instance.submit(
        reg: reg,
        reason: _reason.text,
        refundBank: reg.isPaid
            ? RefundBank(
          bankName: _bank ?? '',
          holderName: _holder.text,
          accountNumber: _account.text.trim(),
        )
            : null,
      );
      if (!mounted) return;
      _reason.clear();
      setState(() {
        _selectedId = null;
        _clearBank();
      });
      showToast(context, 'Request sent. You will be notified once reviewed.');
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _withdraw(CancellationRequest req) async {
    try {
      await CancellationService.instance.withdraw(req.id);
      if (mounted) showToast(context, 'Request withdrawn.');
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'Request Cancellation'),
            Expanded(
              child: StreamBuilder<List<CancellationRequest>>(
                stream: _requests,
                builder: (context, reqSnap) {
                  final requests =
                      reqSnap.data ?? const <CancellationRequest>[];
                  // Pendaftaran yang ada permintaan pending atau approved
                  // tak boleh dipilih lagi
                  final blocked = {
                    for (final r in requests)
                      if (r.status != CancellationStatus.declined) r.id,
                  };
                  return StreamBuilder<List<RegistrationModel>>(
                    stream: _regs,
                    builder: (context, regSnap) {
                      final now = DateTime.now();
                      final eligible = (regSnap.data ?? const [])
                          .where((r) =>
                      r.status == RegistrationStatus.registered &&
                          r.eventStartAt.isAfter(now) &&
                          !blocked.contains(r.id))
                          .toList()
                        ..sort((a, b) => a.eventStartAt.compareTo(b.eventStartAt));
                      if (_selectedId != null &&
                          !eligible.any((r) => r.id == _selectedId)) {
                        _selectedId = null;
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                        children: [
                          _formCard(eligible, regSnap.hasData),
                          if (requests.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 8),
                              child: Text(
                                'MY REQUESTS',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  letterSpacing: 0.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            for (final r in requests) ...[
                              _RequestTile(
                                request: r,
                                onWithdraw: () => _withdraw(r),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formCard(List<RegistrationModel> eligible, bool loaded) {
    final selected = eligible.where((r) => r.id == _selectedId).firstOrNull;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Event',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (!loaded)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.navy),
              ),
            )
          else if (eligible.isEmpty)
            Text(
              'You have no upcoming confirmed registrations that can be '
                  'cancelled.',
              style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
            )
          else
            DropdownButtonFormField<String>(
              // Key berubah bila pilihan berubah, supaya dropdown dibina semula
              key: ValueKey(_selectedId ?? 'none'),
              initialValue: _selectedId,
              isExpanded: true,
              hint: Text(
                'Choose an event',
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
              ),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(10),
              icon: const Icon(LucideIcons.chevronDown, size: 18),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.fieldBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.fieldBorder),
                ),
              ),
              items: [
                for (final r in eligible)
                  DropdownMenuItem(
                    value: r.id,
                    child: Text(
                      '${r.eventTitle}  ·  ${Fmt.dateCompact(r.eventStartAt)}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() {
                _selectedId = v;
                _clearBank();
              }),
            ),
          if (eligible.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Reason',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ReasonField(
              controller: _reason,
              hint: 'Tell us why you want to cancel',
              suggestions: const [
                'Clash with class or exam',
                'Medical reason',
                'Registered by mistake',
              ],
            ),
            // Akaun bank hanya untuk event berbayar
            if (selected != null && selected.isPaid) ...[
              const SizedBox(height: 8),
              Text(
                'Bank Account for Refund',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'The account that should receive the refund of '
                    '${Fmt.money(selected.fee)}. Use an account under your own '
                    'name.',
                style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              _bankFields(),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.info, size: 14, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    selected != null && selected.isPaid
                        ? 'Refunds are subject to approval by the Student '
                        'Affairs Division. Once cancelled, you cannot '
                        'register for this event again.'
                        : 'Once cancelled, you cannot register for this event '
                        'again.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BlackPillButton(
              label: 'Send Request',
              loading: _busy,
              onPressed: () => _submit(eligible),
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(AppColors.fieldBorder),
      enabledBorder: border(AppColors.fieldBorder),
      focusedBorder: border(AppColors.ink),
    );
  }

  Widget _bankFields() {
    final mismatch = _confirmAccount.text.isNotEmpty &&
        _confirmAccount.text != _account.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('bank_${_bank ?? 'none'}'),
          initialValue: _bank,
          isExpanded: true,
          hint: Text(
            'Bank',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
          ),
          dropdownColor: Colors.white,
          menuMaxHeight: 320,
          borderRadius: BorderRadius.circular(10),
          icon: const Icon(LucideIcons.chevronDown, size: 18),
          decoration: _decoration('Bank'),
          items: [
            for (final b in malaysianBanks)
              DropdownMenuItem(
                value: b,
                child: Text(b, style: GoogleFonts.inter(fontSize: 13)),
              ),
          ],
          onChanged: (v) => setState(() => _bank = v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _holder,
          maxLength: 100,
          textCapitalization: TextCapitalization.characters,
          style: GoogleFonts.inter(fontSize: 13),
          decoration: _decoration('Account holder name'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _account,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(17),
          ],
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.inter(fontSize: 13, letterSpacing: 0.5),
          decoration: _decoration('Account number'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _confirmAccount,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(17),
          ],
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.inter(fontSize: 13, letterSpacing: 0.5),
          decoration: _decoration('Confirm account number'),
        ),
        if (mismatch)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Account numbers do not match.',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                color: AppColors.badgePrivate,
              ),
            ),
          ),
      ],
    );
  }
}

class _RequestTile extends StatelessWidget {
  final CancellationRequest request;
  final VoidCallback onWithdraw;

  const _RequestTile({required this.request, required this.onWithdraw});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final (label, color) = switch (r.status) {
      CancellationStatus.pending => ('Pending', const Color(0xFFB8862F)),
      CancellationStatus.approved => ('Approved', AppColors.badgeOpen),
      CancellationStatus.declined => ('Declined', AppColors.badgePrivate),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.eventTitle,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      Fmt.dateCompact(r.eventStartAt),
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Reason: ${r.reason}',
            style: GoogleFonts.inter(fontSize: 12),
          ),
          if (r.status == CancellationStatus.declined &&
              (r.adminNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Note from office: ${r.adminNote}',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.badgePrivate,
              ),
            ),
          ],
          if (r.refundStatus != RefundStatus.none) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  LucideIcons.wallet,
                  size: 14,
                  color: r.refundStatus == RefundStatus.refunded
                      ? AppColors.badgeOpen
                      : const Color(0xFFB8862F),
                ),
                const SizedBox(width: 6),
                Text(
                  r.refundStatus == RefundStatus.refunded
                      ? 'Refunded'
                      : 'Refund in progress',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: r.refundStatus == RefundStatus.refunded
                        ? AppColors.badgeOpen
                        : const Color(0xFFB8862F),
                  ),
                ),
              ],
            ),
          ],
          if (r.status == CancellationStatus.pending)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onWithdraw,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.badgePrivate,
                ),
                child: Text(
                  'Withdraw',
                  style: GoogleFonts.inter(fontSize: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}