import 'package:flutter/material.dart';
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
import 'my_participations_screen.dart';

/// Step 1 Submission (free atau payment), Step 2 Done.
class RegisterEventScreen extends StatefulWidget {
  final EventModel event;
  const RegisterEventScreen({super.key, required this.event});

  @override
  State<RegisterEventScreen> createState() => _RegisterEventScreenState();
}

class _RegisterEventScreenState extends State<RegisterEventScreen> {
  final Stream<StudentProfile> _profile =
      StudentService.instance.watchProfile();

  String? _receipt;
  bool _submitting = false;
  RegistrationStatus? _result;

  EventModel get _event => widget.event;

  Future<void> _pickReceipt() async {
    try {
      final data = await EventService.instance.pickImageBase64(
        maxWidth: 1000,
        quality: 70,
      );
      if (data != null) setState(() => _receipt = data);
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    } catch (_) {
      if (mounted) {
        showToast(context, 'Could not open photos. Please allow photo access.');
      }
    }
  }

  Future<void> _submit(StudentProfile profile) async {
    if (_event.isPaid && _receipt == null) {
      showToast(context, 'Please upload your payment receipt first.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final status = await StudentService.instance.register(
        eventId: _event.id!,
        profile: profile,
        receiptBase64: _receipt,
      );
      if (mounted) setState(() => _result = status);
    } on EventException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _result != null;
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: AppColors.sky,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.maybePop(context),
                      icon: const Icon(LucideIcons.chevronLeft),
                    ),
                    Text(
                      'Register Event',
                      style: GoogleFonts.inter(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              StepIndicator(step: done ? 2 : 1),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(26, 8, 26, 28),
                  children: done ? _doneStep() : _submissionStep(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Step 1 ----------

  List<Widget> _submissionStep() {
    return [
      EventSummaryCard(
        title: _event.title,
        startAt: _event.startAt,
        footer: _event.isPaid
            ? ColorChip(
                label: 'Registration Fee: ${Fmt.money(_event.fee)}',
                background: AppColors.cream,
              )
            : const ColorChip(
                label: 'Free Event',
                background: AppColors.badgeOpen,
                foreground: Colors.white,
              ),
      ),
      const SizedBox(height: 16),
      StreamBuilder<StudentProfile>(
        stream: _profile,
        builder: (context, snap) {
          final profile = snap.data;
          return WhiteCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              children: _event.isPaid
                  ? _paymentSection(profile)
                  : _confirmationSection(profile),
            ),
          );
        },
      ),
    ];
  }

  List<Widget> _confirmationSection(StudentProfile? profile) {
    return [
      Text(
        'Registration Confirmation',
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 6),
      Text(
        'Your registration will use your MyChamp+ student information.',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(fontSize: 11, color: AppColors.muted),
      ),
      const SizedBox(height: 16),
      _studentTile(profile),
      const SizedBox(height: 18),
      _submitButton(profile),
    ];
  }

  List<Widget> _paymentSection(StudentProfile? profile) {
    final qr = _event.bankQrBase64;
    return [
      Text(
        'Payment Required',
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 12),
      _instruction('1. Please make payment of ${Fmt.money(_event.fee)} '
          'using the QR code below.'),
      const SizedBox(height: 10),
      GestureDetector(
        onTap: qr == null
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ImageViewerScreen(title: 'Payment QR', data: qr),
                  ),
                ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Base64Image(
            data: qr,
            width: 150,
            height: 150,
            fit: BoxFit.contain,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Tap the QR to enlarge',
        style: GoogleFonts.inter(fontSize: 10, color: AppColors.muted),
      ),
      const SizedBox(height: 14),
      _instruction('2. Upload your payment receipt.'),
      const SizedBox(height: 10),
      Row(
        children: [
          OutlinedButton.icon(
            onPressed: _submitting ? null : _pickReceipt,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.fieldBorder),
              shape: const StadiumBorder(),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(LucideIcons.upload, size: 14),
            label: Text(
              _receipt == null ? 'Upload file' : 'Change file',
              style: GoogleFonts.inter(fontSize: 11.5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _receipt == null ? 'No file chosen' : 'Receipt attached',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: _receipt == null ? AppColors.muted : AppColors.badgeOpen,
                fontWeight:
                    _receipt == null ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      if (_receipt != null) ...[
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Base64Image(data: _receipt, height: 140, width: double.infinity),
        ),
      ],
      const SizedBox(height: 18),
      _submitButton(profile),
    ];
  }

  Widget _instruction(String text) => Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w500),
        ),
      );

  Widget _studentTile(StudentProfile? p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFDADADA),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0xFF8A8A8A),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.user, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p?.name ?? '...',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  p?.matricNo ?? '',
                  style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _submitButton(StudentProfile? profile) {
    return SizedBox(
      width: 140,
      child: NavyButton(
        label: 'Submit',
        height: 38,
        loading: _submitting,
        onPressed: profile == null ? null : () => _submit(profile),
      ),
    );
  }

  // ---------- Step 2 ----------

  List<Widget> _doneStep() {
    final pending = _result == RegistrationStatus.pending;
    return [
      Icon(
        pending ? LucideIcons.hourglass : LucideIcons.circleCheck,
        size: 40,
        color: AppColors.ink,
      ),
      const SizedBox(height: 8),
      Text(
        pending ? 'Registration Submitted!' : 'Registration Successful!',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 18),
      WhiteCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _event.title,
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(LucideIcons.calendarDays, size: 13),
                const SizedBox(width: 6),
                Text(
                  Fmt.dateCompact(_event.startAt),
                  style: GoogleFonts.inter(fontSize: 11),
                ),
                const SizedBox(width: 18),
                const Icon(LucideIcons.clock, size: 13),
                const SizedBox(width: 6),
                Text(
                  Fmt.time(_event.startAt),
                  style: GoogleFonts.inter(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.info, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pending
                          ? 'Your registration will be confirmed after the '
                              'payment is verified.'
                          : 'Event details can be viewed in My Participations.',
                      style: GoogleFonts.inter(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Center(child: registrationChip(_result!)),
          ],
        ),
      ),
      const SizedBox(height: 22),
      NavyButton(
        label: 'View My Participations',
        height: 40,
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MyParticipationsScreen()),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 40,
        child: OutlinedButton(
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            side: const BorderSide(color: AppColors.navy),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          child: Text(
            'Back to Events',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ];
  }
}
