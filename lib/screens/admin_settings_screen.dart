import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../core/semester.dart';
import '../services/config_service.dart';
import '../services/event_service.dart';
import '../services/semester_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/settings_widgets.dart';

/// Admin: tetapan sistem (sasaran MyChamp dan semester semasa).
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _target = TextEditingController();
  final Stream<SystemSettings> _settings = ConfigService.instance.watch();
  final Stream<List<SemesterRecord>> _semesters =
  SemesterService.instance.watchAll();
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Isi kotak sekali sahaja, supaya apa yang admin sedang taip tak hilang.
  void _fill(SystemSettings s) {
    if (_filled) return;
    _filled = true;
    _target.text = '${s.mychampTarget}';
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ConfigService.instance.saveTarget(
        int.tryParse(_target.text.trim()) ?? 0,
      );
      _toast('Settings saved.');
    } on EventException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _undo(SemesterTimeline t) async {
    final latest = t.latest;
    if (latest == null) return;
    final ok = await _confirm(
      title: 'Undo ${latest.label}?',
      message: 'The ${t.level.label} semester will go back to the previous '
          'one. Use this only if the semester was started by mistake.',
      action: 'Undo',
    );
    if (ok != true || !mounted) return;
    try {
      await SemesterService.instance.undoLatest(t.level);
      _toast('${latest.label} has been undone.');
    } on EventException catch (e) {
      _toast(e.message);
    }
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String action,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          title,
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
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
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Widget _semesterTile(SemesterTimeline t) {
    final current = t.current;
    final latest = t.latest;
    final canUndo = latest != null && latest.canUndo;
    return SettingsTile(
      icon: t.level == StudyLevel.degree
          ? LucideIcons.graduationCap
          : LucideIcons.bookOpen,
      title: '${t.level.label}  ·  ${current.label}',
      subtitle: current.fromRecord
          ? 'Since ${Fmt.date(current.start)}'
          : 'Based on the default calendar',
      trailing: canUndo
          ? TextButton(
        onPressed: () => _undo(t),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.badgePrivate,
          visualDensity: VisualDensity.compact,
        ),
        child: Text(
          'Undo',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      )
          : const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Settings'),
            Expanded(
              child: StreamBuilder<SystemSettings>(
                stream: _settings,
                builder: (context, snap) {
                  final s = snap.data;
                  if (s == null) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  _fill(s);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      SettingsSection(
                        title: 'MyChamp',
                        footer: 'Used for the target progress shown to students '
                            'and the filters in Manage Students.',
                        children: [
                          SettingsNumberTile(
                            icon: LucideIcons.target,
                            title: 'Semester Target',
                            subtitle: 'Points each student should collect',
                            controller: _target,
                            suffix: 'pts',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BlackPillButton(
                        label: 'Save Settings',
                        loading: _saving,
                        onPressed: _save,
                      ),
                      const SizedBox(height: 26),
                      StreamBuilder<List<SemesterRecord>>(
                        stream: _semesters,
                        builder: (context, semSnap) {
                          final records =
                              semSnap.data ?? const <SemesterRecord>[];
                          return SettingsSection(
                            title: 'Academic Semester',
                            footer: 'Start a new semester once the previous '
                                'one has ended. Events and points from that '
                                'day count towards the new semester. Level is '
                                'read from the matric number: D for Degree, '
                                'E for Diploma.',
                            children: [
                              for (final level in StudyLevel.values)
                                _semesterTile(SemesterTimeline(level, records)),
                              SettingsTile(
                                icon: LucideIcons.calendarPlus,
                                title: 'Start New Semester',
                                color: AppColors.navy,
                                onTap: semSnap.hasData
                                    ? () => showStartSemesterSheet(
                                  context,
                                  records,
                                )
                                    : null,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 26),
                      SettingsSection(
                        title: 'About',
                        children: [
                          SettingsTile(
                            icon: LucideIcons.info,
                            title: 'MyChamp+',
                            subtitle: 'Version $kAppVersion',
                          ),
                        ],
                      ),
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
}

/// Bottom sheet "Start New Semester". Admin pilih tahap dulu, kemudian
/// sistem cadang semester seterusnya.
Future<void> showStartSemesterSheet(
    BuildContext context,
    List<SemesterRecord> records,
    ) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _StartSemesterSheet(records: records),
  );
}

class _StartSemesterSheet extends StatefulWidget {
  final List<SemesterRecord> records;
  const _StartSemesterSheet({required this.records});

  @override
  State<_StartSemesterSheet> createState() => _StartSemesterSheetState();
}

class _StartSemesterSheetState extends State<_StartSemesterSheet> {
  StudyLevel? _level;
  int _number = 1;
  int _startYear = DateTime.now().year;
  bool _saving = false;

  SemesterTimeline _timeline(StudyLevel l) =>
      SemesterTimeline(l, widget.records);

  void _pickLevel(StudyLevel l) {
    final (n, y) = _timeline(l).current.next;
    setState(() {
      _level = l;
      _number = n;
      _startYear = y;
    });
  }

  String get _label => 'Semester $_number $_startYear/${_startYear + 1}';

  /// Pilihan sesi: tahun lepas hingga tahun depan.
  List<int> get _years {
    final now = DateTime.now().year;
    return {now - 1, now, now + 1, _startYear}.toList()..sort();
  }

  Future<void> _start() async {
    final level = _level;
    if (level == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Start $_label?',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          '${_timeline(level).current.label} for ${level.label} students will '
              'end today. From today, events and points count towards $_label.',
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
            child: const Text('Start'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await SemesterService.instance.startNew(
        level: level,
        number: _number,
        startYear: _startYear,
      );
      nav.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('$_label started for ${level.label}.')),
        );
    } on EventException catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _levelOption(StudyLevel l) {
    final selected = _level == l;
    final current = _timeline(l).current;
    return Expanded(
      child: InkWell(
        onTap: () => _pickLevel(l),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : AppColors.adminBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                l == StudyLevel.degree
                    ? LucideIcons.graduationCap
                    : LucideIcons.bookOpen,
                size: 20,
                color: selected ? Colors.white : AppColors.navy,
              ),
              const SizedBox(height: 8),
              Text(
                l.label,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
              Text(
                'Now: ${current.label}',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: selected ? Colors.white70 : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration get _fieldDecoration => InputDecoration(
    filled: true,
    fillColor: AppColors.adminBg,
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final level = _level;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Start New Semester',
              style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const FieldLabel('Level', required: true),
            Row(
              children: [
                _levelOption(StudyLevel.degree),
                const SizedBox(width: 10),
                _levelOption(StudyLevel.diploma),
              ],
            ),
            if (level != null) ...[
              const FieldLabel('New semester', required: true),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('n$level$_number'),
                      initialValue: _number,
                      dropdownColor: Colors.white,
                      decoration: _fieldDecoration,
                      style:
                      GoogleFonts.inter(fontSize: 13, color: AppColors.ink),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('Semester 1')),
                        DropdownMenuItem(value: 2, child: Text('Semester 2')),
                      ],
                      onChanged: (v) => setState(() => _number = v ?? 1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('y$level$_startYear'),
                      initialValue: _startYear,
                      dropdownColor: Colors.white,
                      decoration: _fieldDecoration,
                      style:
                      GoogleFonts.inter(fontSize: 13, color: AppColors.ink),
                      items: [
                        for (final y in _years)
                          DropdownMenuItem(
                            value: y,
                            child: Text('$y/${y + 1}'),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => _startYear = v ?? _startYear),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E5E5)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.info, size: 16, color: AppColors.navy),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Starts today, ${Fmt.date(DateTime.now())}. Start the '
                            'new semester once the previous semester has ended.',
                        style: GoogleFonts.inter(fontSize: 11.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            BlackPillButton(
              label: 'Start Semester',
              loading: _saving,
              onPressed: level == null ? null : _start,
            ),
          ],
        ),
      ),
    );
  }
}