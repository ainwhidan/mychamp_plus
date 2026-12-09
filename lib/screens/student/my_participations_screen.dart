import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/registration_model.dart';
import '../../services/student_service.dart';
import '../../widgets/student_widgets.dart';
import 'student_event_details_screen.dart';

/// Event yang student sertai. Pendaftaran yang ditolak admin tak dipaparkan.
class MyParticipationsScreen extends StatefulWidget {
  const MyParticipationsScreen({super.key});

  @override
  State<MyParticipationsScreen> createState() => _MyParticipationsScreenState();
}

class _MyParticipationsScreenState extends State<MyParticipationsScreen> {
  final Stream<List<RegistrationModel>> _regs =
  StudentService.instance.watchMyRegistrations();

  @override
  Widget build(BuildContext context) {
    const title = 'My Participations';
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
                    title,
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
                      text: 'Could not load your registrations.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  final list = snap.data!
                      .where((r) => r.status != RegistrationStatus.rejected)
                      .toList();
                  if (list.isEmpty) {
                    return EmptyMessage(
                      icon: LucideIcons.clipboardList,
                      text: 'You have not registered for any events yet.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _RegistrationTile(reg: list[i]),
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

class _RegistrationTile extends StatelessWidget {
  final RegistrationModel reg;
  const _RegistrationTile({required this.reg});

  @override
  Widget build(BuildContext context) {
    final past = reg.eventStartAt.isBefore(DateTime.now());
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
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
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
                      '${Fmt.time(reg.eventStartAt)}  ·  ${reg.eventVenue}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        color: AppColors.muted,
                      ),
                    ),
                    if (reg.isPaid)
                      Text(
                        'Fee: ${Fmt.money(reg.fee)}',
                        style: GoogleFonts.inter(fontSize: 10.5),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        registrationChip(reg.status),
                        if (past) ...[
                          const SizedBox(width: 6),
                          const ColorChip(
                            label: 'Past',
                            background: Color(0xFFD9D9D9),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(LucideIcons.chevronRight, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}