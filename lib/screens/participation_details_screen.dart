import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/registration_model.dart';
import '../services/discipline_service.dart';
import '../services/student_admin_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/student_admin_widgets.dart';
import 'event_details_screen.dart';
import 'revoke_form_screen.dart';
import 'student_details_screen.dart';

/// Admin: butiran satu participation student, dengan butang Revoke.
class ParticipationDetailsScreen extends StatefulWidget {
  final String registrationId;
  final StudentSummary student;

  const ParticipationDetailsScreen({
    super.key,
    required this.registrationId,
    required this.student,
  });

  @override
  State<ParticipationDetailsScreen> createState() =>
      _ParticipationDetailsScreenState();
}

class _ParticipationDetailsScreenState
    extends State<ParticipationDetailsScreen> {
  late final Stream<RegistrationModel?> _reg =
  DisciplineService.instance.watchRegistration(widget.registrationId);

  String _statusText(RegistrationModel r) {
    if (r.isRevoked) return 'Registration revoked';
    if (r.checkInRevoked) return 'Check-in revoked';
    if (r.isCheckedIn) return 'Present';
    return switch (r.status) {
      RegistrationStatus.pending => 'Pending payment verification',
      RegistrationStatus.rejected => 'Payment rejected',
      RegistrationStatus.revoked => 'Registration revoked',
      RegistrationStatus.registered =>
      r.eventStartAt.isBefore(DateTime.now()) ? 'Absent' : 'Registered',
    };
  }

  Future<void> _openRevoke(RegistrationModel r) async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RevokeFormScreen(reg: r, student: widget.student),
      ),
    );
    if (done == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Revoked. The student has been notified.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Student Details'),
            Expanded(
              child: StreamBuilder<RegistrationModel?>(
                stream: _reg,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final r = snap.data;
                  if (r == null) {
                    return Center(
                      child: Text(
                        'This record no longer exists.',
                        style: GoogleFonts.inter(color: AppColors.muted),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      StudentInfoCard(student: widget.student),
                      const SizedBox(height: 16),
                      _detailsCard(r),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailsCard(RegistrationModel r) {
    final chip = participationChip(r);
    final canRevoke = r.status == RegistrationStatus.registered;
    final points = r.pointsAwarded ?? r.eventPoints ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            r.eventTitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          if (chip != null) ...[
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: chip.$2,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  chip.$1,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          InfoLine(label: 'Status', value: _statusText(r)),
          InfoLine(
            label: 'Event date',
            value: '${Fmt.date(r.eventStartAt)}, ${Fmt.time(r.eventStartAt)}',
          ),
          InfoLine(label: 'Venue', value: r.eventVenue),
          if (r.createdAt != null)
            InfoLine(
              label: 'Registered on',
              value: '${Fmt.date(r.createdAt!)}, ${Fmt.time(r.createdAt!)}',
            ),
          InfoLine(
            label: 'Check-in',
            value: r.isCheckedIn
                ? Fmt.time(r.checkedInAt!)
                : r.revokedCheckedInAt != null
                ? '${Fmt.time(r.revokedCheckedInAt!)} (revoked)'
                : 'Not checked in',
          ),
          InfoLine(
            label: 'Points',
            value: r.isCheckedIn ? '+$points pts' : '0 pts',
          ),
          if (r.isPaid) InfoLine(label: 'Fee', value: Fmt.money(r.fee)),
          if (r.hasRevocation) ...[
            const SizedBox(height: 12),
            _revocationBox(r),
          ],
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EventDetailsScreen(eventId: r.eventId),
                ),
              ),
              icon: const Icon(LucideIcons.externalLink, size: 15),
              label: Text('View Event', style: GoogleFonts.inter(fontSize: 12.5)),
              style: TextButton.styleFrom(foregroundColor: AppColors.link),
            ),
          ),
          const SizedBox(height: 6),
          if (canRevoke)
            Center(
              child: SizedBox(
                width: 172,
                height: 44,
                child: FilledButton(
                  onPressed: () => _openRevoke(r),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Revoke',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            )
          else if (!r.isRevoked)
            Text(
              r.status == RegistrationStatus.pending
                  ? 'Payment is still pending. Use Manage Payment to approve '
                  'or reject it.'
                  : 'Only confirmed registrations can be revoked.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.muted),
            ),
        ],
      ),
    );
  }

  Widget _revocationBox(RegistrationModel r) {
    final isCheckIn = r.revokeType == 'checkin';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.badgePrivate.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.badgePrivate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCheckIn ? 'Participation revoked' : 'Registration revoked',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.badgePrivate,
            ),
          ),
          const SizedBox(height: 4),
          if (r.revokedAt != null)
            InfoLine(
              label: 'Revoked on',
              value: '${Fmt.date(r.revokedAt!)}, ${Fmt.time(r.revokedAt!)}',
            ),
          InfoLine(
            label: 'Points deducted',
            value: '${r.revokedPoints ?? 0} pts',
          ),
          InfoLine(label: 'Reason', value: r.revokeReason ?? '-'),
        ],
      ),
    );
  }
}