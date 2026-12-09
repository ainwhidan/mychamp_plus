import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/registration_model.dart';
import '../../services/student_service.dart';
import '../../widgets/base64_image.dart';
import '../../widgets/student_widgets.dart';
import 'student_event_details_screen.dart';

/// Rekod bayaran student dengan status dari admin: Approved, Pending, Rejected, Revoked.
class PaymentRecordsScreen extends StatefulWidget {
  const PaymentRecordsScreen({super.key});

  @override
  State<PaymentRecordsScreen> createState() => _PaymentRecordsScreenState();
}

class _PaymentRecordsScreenState extends State<PaymentRecordsScreen> {
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  Text(
                    'Payment Records',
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
              child: StreamBuilder<List<RegistrationModel>>(
                stream: _regs,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const EmptyMessage(
                      icon: LucideIcons.wifiOff,
                      text: 'Could not load your payment records.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = snap.data!.where((r) => r.isPaid).toList()
                    ..sort((a, b) => (b.createdAt ?? b.eventStartAt)
                        .compareTo(a.createdAt ?? a.eventStartAt));
                  if (list.isEmpty) {
                    return const EmptyMessage(
                      icon: LucideIcons.receipt,
                      text: 'No payment records yet.\n'
                          'Payments for paid events will appear here.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _PaymentTile(reg: list[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final RegistrationModel reg;
  const _PaymentTile({required this.reg});

  ColorChip get _chip => switch (reg.status) {
    RegistrationStatus.registered => const ColorChip(
      label: 'Approved',
      background: AppColors.badgeOpen,
      foreground: Colors.white,
    ),
    RegistrationStatus.pending =>
    const ColorChip(label: 'Pending', background: AppColors.cream),
    RegistrationStatus.rejected => const ColorChip(
      label: 'Rejected',
      background: AppColors.badgePrivate,
      foreground: Colors.white,
    ),
    RegistrationStatus.revoked => const ColorChip(
      label: 'Revoked',
      background: AppColors.badgePrivate,
      foreground: Colors.white,
    ),
  };

  String? get _note => switch (reg.status) {
    RegistrationStatus.registered => null,
    RegistrationStatus.pending =>
    'Waiting for the organiser to verify your payment.',
    RegistrationStatus.rejected =>
    'Payment rejected. You can register again if slots are still available.',
    RegistrationStatus.revoked =>
    'Registration revoked by the organiser. Any refund will be arranged '
        'by the organiser.',
  };

  void _viewReceipt(BuildContext context) {
    final receipt = reg.receiptBase64;
    if (receipt == null || receipt.isEmpty) {
      showToast(context, 'No receipt was uploaded.');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ImageViewerScreen(title: 'My Receipt', data: receipt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final submitted = reg.createdAt;
    final note = _note;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentEventDetailsScreen(eventId: reg.eventId),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DateBox(date: reg.eventStartAt),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reg.eventTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Fee: ${Fmt.money(reg.fee)}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (submitted != null)
                          Text(
                            'Submitted ${Fmt.dateCompact(submitted)}, '
                                '${Fmt.time(submitted)}',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  InkWell(
                    onTap: () => _viewReceipt(context),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFC4C4C4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.folder, size: 12),
                          const SizedBox(width: 6),
                          Text(
                            'View Receipt',
                            style: GoogleFonts.inter(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  _chip,
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.info, size: 13, color: AppColors.muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        note,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          color: AppColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}