import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/registration_model.dart';
import '../services/discipline_service.dart';
import '../services/event_service.dart';
import '../services/student_admin_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/student_admin_widgets.dart';

/// Admin: borang revoke participation (check-in) atau registration.
/// Pop dengan true bila berjaya.
class RevokeFormScreen extends StatefulWidget {
  final RegistrationModel reg;
  final StudentSummary student;

  const RevokeFormScreen({super.key, required this.reg, required this.student});

  @override
  State<RevokeFormScreen> createState() => _RevokeFormScreenState();
}

class _RevokeFormScreenState extends State<RevokeFormScreen> {
  final _reason = TextEditingController();
  late RevokeType _type = _canRevokeParticipation
      ? RevokeType.participation
      : RevokeType.registration;
  bool _busy = false;

  RegistrationModel get _r => widget.reg;
  bool get _canRevokeParticipation => _r.isCheckedIn && !_r.checkInRevoked;
  int get _points => _r.isCheckedIn ? (_r.pointsAwarded ?? 0) : 0;
  bool get _reasonOk =>
      _reason.text.trim().length >= DisciplineService.minReasonLength;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!_reasonOk) {
      _toast(
        'Please give a clear reason (at least '
            '${DisciplineService.minReasonLength} characters).',
      );
      return;
    }
    final isReg = _type == RevokeType.registration;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isReg ? 'Revoke registration?' : 'Revoke participation?'),
        content: Text(
          '${widget.student.name} will be notified by app and email. '
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await DisciplineService.instance.revoke(
        reg: _r,
        type: _type,
        reason: _reason.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on EventException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pointsLine =
    _points > 0 ? ' $_points MyChamp points will be deducted.' : '';

    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Revoke'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  StudentInfoCard(student: widget.student),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            _r.eventTitle,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            Fmt.date(_r.eventStartAt),
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _label('Revoke type'),
                        const SizedBox(height: 8),
                        _option(
                          type: RevokeType.participation,
                          title: 'Revoke Participation',
                          body: _canRevokeParticipation
                              ? 'Removes the check-in.$pointsLine The '
                              'registration stays, but the student cannot '
                              'check in again for this event.'
                              : _r.checkInRevoked
                              ? 'Already revoked for this event.'
                              : 'Not available. This student has not '
                              'checked in.',
                          enabled: _canRevokeParticipation,
                        ),
                        const SizedBox(height: 10),
                        _option(
                          type: RevokeType.registration,
                          title: 'Revoke Registration',
                          body: 'Cancels the registration and returns the '
                              'slot to the event.$pointsLine The student '
                              'cannot register for this event again.',
                          enabled: true,
                        ),
                        if (_type == RevokeType.registration && _r.isPaid) ...[
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                LucideIcons.info,
                                size: 14,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'This is a paid event (${Fmt.money(_r.fee)}). '
                                      'Refund, if any, is handled manually by the '
                                      'organiser.',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        _label('Reason'),
                        const SizedBox(height: 8),
                        ReasonField(
                          controller: _reason,
                          onChanged: (_) => setState(() {}),
                          hint: 'Explain why this is being revoked. The '
                              'student will see this reason.',
                          suggestions: _type == RevokeType.participation
                              ? const [
                            'Proxy attendance',
                            'Not present during the event',
                            'Left before the event ended',
                          ]
                              : const [
                            'Student requested cancellation',
                            'Not eligible for this event',
                            'Duplicate registration',
                          ],
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: SizedBox(
                            width: 190,
                            child: BlackPillButton(
                              label: 'Submit',
                              loading: _busy,
                              onPressed: _submit,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text,
    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700),
  );

  Widget _option({
    required RevokeType type,
    required String title,
    required String body,
    required bool enabled,
  }) {
    final selected = _type == type;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? () => setState(() => _type = type) : null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? Colors.black : AppColors.fieldBorder,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected ? LucideIcons.circleDot : LucideIcons.circle,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        body,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}