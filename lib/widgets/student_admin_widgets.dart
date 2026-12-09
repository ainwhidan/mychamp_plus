import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../services/discipline_service.dart';
import '../services/event_service.dart';
import '../services/student_admin_service.dart';
import 'form_widgets.dart';

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Kad kuning nama, no. matrik dan tahun pengambilan student.
class StudentInfoCard extends StatelessWidget {
  final StudentSummary student;
  const StudentInfoCard({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final s = student;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          _avatar(s.photoUrl),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: [
                Text(
                  s.name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  s.matricNo,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (s.intakeYear != null)
                  Text(
                    'Intake ${s.intakeYear}',
                    style: GoogleFonts.inter(fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _avatar(String? url) {
    final fallback = Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
      ),
      child: const Icon(LucideIcons.user, size: 22, color: AppColors.muted),
    );
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

/// Jalur merah bila akaun digantung.
class SuspendedBanner extends StatelessWidget {
  final StudentSummary student;
  const SuspendedBanner({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final since = student.suspendedAt;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.badgePrivate.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.badgePrivate),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.ban, size: 16, color: AppColors.badgePrivate),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  since == null
                      ? 'Account suspended'
                      : 'Account suspended since ${Fmt.dateCompact(since)}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.badgePrivate,
                  ),
                ),
                if ((student.suspendReason ?? '').isNotEmpty)
                  Text(
                    student.suspendReason!,
                    style: GoogleFonts.inter(fontSize: 11.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris label dan nilai dalam kad butiran.
class InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const InfoLine({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak sebab dengan pilihan pantas. Tekan cip untuk isi teks.
class ReasonField extends StatelessWidget {
  final TextEditingController controller;
  final List<String> suggestions;
  final String hint;
  final ValueChanged<String>? onChanged;

  const ReasonField({
    super.key,
    required this.controller,
    this.suggestions = const [],
    this.hint = 'Explain the reason for this action',
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (suggestions.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in suggestions)
                ActionChip(
                  label: Text(s),
                  labelStyle: GoogleFonts.inter(fontSize: 11),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.fieldBorder),
                  shape: const StadiumBorder(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    controller.text = s;
                    controller.selection = TextSelection.collapsed(
                      offset: s.length,
                    );
                    onChanged?.call(s);
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: controller,
          onChanged: onChanged,
          minLines: 3,
          maxLines: 5,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          style: GoogleFonts.inter(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.fieldBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.fieldBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _sheetFrame(BuildContext context, List<Widget> children) {
  return Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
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
            ...children,
          ],
        ),
      ),
    ),
  );
}

Text _sheetTitle(String text) => Text(
  text,
  style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700),
);

Text _sheetBody(String text) => Text(
  text,
  style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
);

// ------------------------------------------------------------- Suspend

/// Bottom sheet untuk gantung akaun atau tarik balik gantungan.
Future<void> showSuspendSheet(
    BuildContext context,
    StudentSummary student,
    ) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.adminBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _SuspendSheet(student: student),
  );
  if (done == true && context.mounted) {
    _toast(
      context,
      student.suspended
          ? 'Suspension lifted for ${student.name}.'
          : '${student.name} has been suspended.',
    );
  }
}

class _SuspendSheet extends StatefulWidget {
  final StudentSummary student;
  const _SuspendSheet({required this.student});

  @override
  State<_SuspendSheet> createState() => _SuspendSheetState();
}

class _SuspendSheetState extends State<_SuspendSheet> {
  final _reason = TextEditingController();
  bool _busy = false;

  bool get _lifting => widget.student.suspended;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await DisciplineService.instance.setSuspended(
        uid: widget.student.uid,
        suspend: !_lifting,
        reason: _reason.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on EventException catch (e) {
      if (mounted) _toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _sheetFrame(context, [
      _sheetTitle(_lifting ? 'Lift Suspension' : 'Suspend Account'),
      const SizedBox(height: 6),
      _sheetBody(
        _lifting
            ? '${widget.student.name} will be able to register for events again.'
            : '${widget.student.name} will not be able to register for new '
            'events. They can still sign in and view their records and '
            'points. You can lift this at any time.',
      ),
      const SizedBox(height: 16),
      ReasonField(
        controller: _reason,
        suggestions: _lifting
            ? const ['Issue resolved', 'Suspended by mistake']
            : const [
          'Repeated proxy attendance',
          'Submitted a fake payment receipt',
          'Misconduct during event',
        ],
      ),
      const SizedBox(height: 8),
      BlackPillButton(
        label: _lifting ? 'Lift Suspension' : 'Suspend Account',
        loading: _busy,
        onPressed: _submit,
      ),
    ]);
  }
}

// ------------------------------------------------------- Adjust points

/// Bottom sheet untuk tambah atau tolak points secara manual.
Future<void> showAdjustPointsSheet(
    BuildContext context,
    StudentSummary student,
    ) async {
  final after = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.adminBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _AdjustPointsSheet(student: student),
  );
  if (after != null && context.mounted) {
    _toast(context, '${student.name} now has $after points.');
  }
}

class _AdjustPointsSheet extends StatefulWidget {
  final StudentSummary student;
  const _AdjustPointsSheet({required this.student});

  @override
  State<_AdjustPointsSheet> createState() => _AdjustPointsSheetState();
}

class _AdjustPointsSheetState extends State<_AdjustPointsSheet> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _add = true;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  int get _value => int.tryParse(_amount.text.trim()) ?? 0;

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final after = await DisciplineService.instance.adjustPoints(
        uid: widget.student.uid,
        delta: _add ? _value : -_value,
        reason: _reason.text,
      );
      if (mounted) Navigator.pop(context, after);
    } on EventException catch (e) {
      if (mounted) _toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _mode(String label, bool add) {
    final selected = _add == add;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _add = add),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? Colors.black : AppColors.fieldBorder,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.student.points;
    final preview = current + (_add ? _value : -_value);
    return _sheetFrame(context, [
      _sheetTitle('Adjust Points'),
      const SizedBox(height: 6),
      _sheetBody(
        'Use this only to correct a record, for example when a student '
            'attended but could not check in. Every adjustment is logged.',
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          _mode('Add', true),
          const SizedBox(width: 10),
          _mode('Deduct', false),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _amount,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onChanged: (_) => setState(() {}),
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'Amount of points',
          hintStyle: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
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
      ),
      const SizedBox(height: 8),
      Text(
        'Current: $current pts   New total: ${preview < 0 ? 'invalid' : '$preview pts'}',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: preview < 0 ? AppColors.badgePrivate : AppColors.ink,
        ),
      ),
      const SizedBox(height: 14),
      ReasonField(
        controller: _reason,
        suggestions: const [
          'Attended but could not check in',
          'Points awarded by mistake',
        ],
      ),
      const SizedBox(height: 8),
      BlackPillButton(label: 'Save', loading: _busy, onPressed: _submit),
    ]);
  }
}

// ---------------------------------------------------------------- Email

/// Buka app email dengan alamat student. Kalau tiada app email
/// (contohnya simulator), alamat disalin ke clipboard.
Future<void> emailStudent(BuildContext context, StudentSummary student) async {
  final uri = Uri(
    scheme: 'mailto',
    path: student.email,
    query: 'subject=${Uri.encodeComponent('MyChamp+ : ${student.matricNo}')}',
  );
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    await Clipboard.setData(ClipboardData(text: student.email));
    if (context.mounted) {
      _toast(context, 'No email app found. Email copied: ${student.email}');
    }
  }
}