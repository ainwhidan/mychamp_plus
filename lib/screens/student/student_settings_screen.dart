import 'package:app_settings/app_settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_colors.dart';
import '../../services/notification_service.dart';
import '../../services/reminder_service.dart';
import '../../widgets/settings_widgets.dart';
import '../../widgets/student_widgets.dart';

/// Student: pilihan reminder, kebenaran telefon, inbox dan privasi.
class StudentSettingsScreen extends StatefulWidget {
  const StudentSettingsScreen({super.key});

  @override
  State<StudentSettingsScreen> createState() => _StudentSettingsScreenState();
}

class _StudentSettingsScreenState extends State<StudentSettingsScreen>
    with WidgetsBindingObserver {
  ReminderPrefs _prefs = ReminderService.prefs;
  bool? _notifAllowed;
  bool _savingPrefs = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Bila student kembali dari tetapan telefon, semak semula kebenaran.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermission();
  }

  Future<void> _load() async {
    await ReminderService.loadPrefs();
    if (mounted) setState(() => _prefs = ReminderService.prefs);
    await _checkPermission();
  }

  Future<void> _checkPermission() async {
    final allowed = await ReminderService.notificationsEnabled();
    if (mounted) setState(() => _notifAllowed = allowed);
  }

  Future<void> _setPrefs(ReminderPrefs value) async {
    final old = _prefs;
    setState(() {
      _prefs = value;
      _savingPrefs = true;
    });
    try {
      await ReminderService.savePrefs(value);
    } catch (_) {
      if (!mounted) return;
      setState(() => _prefs = old);
      showToast(context, 'Could not save your reminder settings.');
    } finally {
      if (mounted) setState(() => _savingPrefs = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationService.instance.markStudentInboxRead();
      if (mounted) showToast(context, 'All notifications marked as read.');
    } catch (_) {
      if (mounted) showToast(context, 'Could not update notifications.');
    }
  }

  Future<void> _clearMessages() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Clear messages?',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Messages from the organiser (payment, revoke and account updates) '
              'will be removed from your inbox. Your records are not affected.',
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
            style: TextButton.styleFrom(foregroundColor: AppColors.badgePrivate),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications');
      final snap = await col.get();
      // Batch Firestore had 500 operasi
      for (var i = 0; i < snap.docs.length; i += 400) {
        final batch = FirebaseFirestore.instance.batch();
        for (final d in snap.docs.skip(i).take(400)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
      if (mounted) showToast(context, 'Messages cleared.');
    } catch (_) {
      if (mounted) showToast(context, 'Could not clear messages.');
    }
  }

  void _showPrivacy() {
    showInfoDialog(
      context,
      title: 'Privacy & Data',
      paragraphs: const [
        'MyChamp+ stores your name, UPSI student email, matric number and '
            'profile photo from your Google account to identify you at events.',
        'For each event, it stores your registration, payment receipt (for '
            'paid events), check-in time and the MyChamp points you earned.',
        'This data is only used to manage UPSI event participation and '
            'MyChamp points. Only you and the event organisers can see it.',
        'Reminders are scheduled on your phone. You can turn them off above '
            'at any time.',
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final switchesEnabled = !_savingPrefs;

    return Scaffold(
      backgroundColor: AppColors.sky,
      body: SafeArea(
        child: Column(
          children: [
            const StudentPageHeader(title: 'Settings'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  SettingsSection(
                    title: 'Reminders',
                    footer: 'Reminders are sent to your phone for events you '
                        'have registered for, even when the app is closed.',
                    children: [
                      SettingsSwitchTile(
                        icon: LucideIcons.alarmClock,
                        title: '12 hours before',
                        subtitle: 'A heads up the night before',
                        value: _prefs.before12h,
                        onChanged: switchesEnabled
                            ? (v) => _setPrefs(_prefs.copyWith(before12h: v))
                            : null,
                      ),
                      SettingsSwitchTile(
                        icon: LucideIcons.calendarClock,
                        title: 'When the event starts',
                        value: _prefs.atStart,
                        onChanged: switchesEnabled
                            ? (v) => _setPrefs(_prefs.copyWith(atStart: v))
                            : null,
                      ),
                      SettingsSwitchTile(
                        icon: LucideIcons.scanLine,
                        title: 'When check-in opens',
                        subtitle: 'So you do not miss your points',
                        value: _prefs.checkInOpen,
                        onChanged: switchesEnabled
                            ? (v) => _setPrefs(_prefs.copyWith(checkInOpen: v))
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SettingsSection(
                    title: 'Phone Permissions',
                    footer: 'If you tapped "Don\'t Allow" before, turn it on in '
                        'your phone settings.',
                    children: [
                      SettingsTile(
                        icon: LucideIcons.bell,
                        title: 'Notifications',
                        subtitle: switch (_notifAllowed) {
                          true => 'Allowed',
                          false => 'Turned off. Reminders will not appear.',
                          null => 'Checking...',
                        },
                        trailing: _statusDot(_notifAllowed),
                        onTap: () => AppSettings.openAppSettings(
                          type: AppSettingsType.notification,
                        ),
                      ),
                      SettingsTile(
                        icon: LucideIcons.camera,
                        title: 'Camera',
                        subtitle: 'Needed to scan the check-in QR',
                        onTap: () => AppSettings.openAppSettings(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SettingsSection(
                    title: 'Inbox',
                    children: [
                      SettingsTile(
                        icon: LucideIcons.checkCheck,
                        title: 'Mark all as read',
                        onTap: _markAllRead,
                      ),
                      SettingsTile(
                        icon: LucideIcons.trash2,
                        title: 'Clear organiser messages',
                        color: AppColors.badgePrivate,
                        onTap: _clearMessages,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SettingsSection(
                    title: 'About',
                    children: [
                      SettingsTile(
                        icon: LucideIcons.mail,
                        title: 'Signed in as',
                        subtitle: email,
                      ),
                      SettingsTile(
                        icon: LucideIcons.shieldCheck,
                        title: 'Privacy & Data',
                        subtitle: 'What MyChamp+ stores and why',
                        onTap: _showPrivacy,
                      ),
                      SettingsTile(
                        icon: LucideIcons.info,
                        title: 'MyChamp+',
                        subtitle: 'Version $kAppVersion',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusDot(bool? allowed) {
    final color = switch (allowed) {
      true => AppColors.badgeOpen,
      false => AppColors.badgePrivate,
      null => AppColors.fieldBorder,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        const Icon(LucideIcons.chevronRight, size: 18, color: AppColors.muted),
      ],
    );
  }
}