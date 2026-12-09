import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/student_service.dart';
import 'student_event_details_screen.dart';

Future<void> showJoinCodeSheet(BuildContext context, [String? initialCode]) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _JoinCodeSheet(initialCode: initialCode),
  );
}

class _JoinCodeSheet extends StatefulWidget {
  final String? initialCode;
  const _JoinCodeSheet({this.initialCode});

  @override
  State<_JoinCodeSheet> createState() => _JoinCodeSheetState();
}

class _JoinCodeSheetState extends State<_JoinCodeSheet> {
  late final TextEditingController _code =
      TextEditingController(text: widget.initialCode ?? '');

  bool _loading = false;
  String? _error;
  EventModel? _found;

  @override
  void initState() {
    super.initState();
    if ((widget.initialCode ?? '').length == 6) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final code = _code.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _error = 'Invite codes have 6 characters.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _found = null;
    });
    try {
      final event = await EventService.instance.findByInviteCode(code);
      if (!mounted) return;
      if (event == null || event.isDraft) {
        setState(() => _error = 'Invalid or expired code. Check with your lecturer.');
        return;
      }
      setState(() => _found = event);
      // Simpan supaya student tak perlu masukkan code lagi
      await StudentService.instance.setSaved(event.id!, true);
    } on EventException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openEvent() {
    final event = _found;
    if (event == null) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => StudentEventDetailsScreen(eventId: event.id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD0D0D0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Join with Code',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Enter the 6-character code shared by your lecturer or club.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: widget.initialCode == null,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            onChanged: (_) {
              if (_error != null || _found != null) {
                setState(() {
                  _error = null;
                  _found = null;
                });
              }
            },
            onSubmitted: (_) => _lookup(),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
              TextInputFormatter.withFunction(
                (_, value) => value.copyWith(text: value.text.toUpperCase()),
              ),
            ],
            style: GoogleFonts.robotoMono(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: 8,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'ABC123',
              hintStyle: GoogleFonts.robotoMono(
                fontSize: 24,
                letterSpacing: 8,
                color: const Color(0xFFC4C4C4),
              ),
              errorText: _error,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (found != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          found.title,
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        LucideIcons.lock,
                        size: 14,
                        color: AppColors.badgePrivate,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${Fmt.dateCompact(found.startAt)}  ·  ${found.points} pts  ·  '
                    '${found.registeredCount}/${found.capacity}',
                    style: GoogleFonts.inter(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Saved to your Saved tab, so you will not need the code again.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 10.5, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 46,
            child: FilledButton(
              onPressed: _loading ? null : (found == null ? _lookup : _openEvent),
              style: FilledButton.styleFrom(
                backgroundColor: found == null ? AppColors.navy : Colors.black,
                shape: const StadiumBorder(),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(found == null ? 'Find Event' : 'View and Register'),
            ),
          ),
        ],
      ),
    );
  }
}
