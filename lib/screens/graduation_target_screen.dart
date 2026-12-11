import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/config_service.dart';
import '../services/event_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/settings_widgets.dart';

/// Admin Settings › MyChamp Points. Jumlah points yang perlu dikumpul
/// sepanjang pengajian untuk syarat bergraduat.
class GraduationTargetScreen extends StatefulWidget {
  const GraduationTargetScreen({super.key});

  @override
  State<GraduationTargetScreen> createState() => _GraduationTargetScreenState();
}

class _GraduationTargetScreenState extends State<GraduationTargetScreen> {
  final _target = TextEditingController();
  final Stream<SystemSettings> _settings = ConfigService.instance.watch();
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
      _toast('Graduation target saved.');
    } on EventException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'MyChamp Points'),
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
                        title: 'Graduation Requirement',
                        footer: 'Total MyChamp points a student must collect '
                            'throughout their studies to graduate. Used for '
                            'the progress bar shown to students and the '
                            'filters in Manage Students.',
                        children: [
                          SettingsNumberTile(
                            icon: LucideIcons.target,
                            title: 'Graduation Target',
                            subtitle: 'Points needed to graduate',
                            controller: _target,
                            suffix: 'pts',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BlackPillButton(
                        label: 'Save',
                        loading: _saving,
                        onPressed: _save,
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