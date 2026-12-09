import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/admin_profile_service.dart';
import '../services/cancellation_service.dart';
import '../services/event_service.dart';
import '../widgets/event_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/settings_widgets.dart';
import 'admin_help_screen.dart';
import 'cancellation_requests_screen.dart';

/// Admin: profil, gambar, tukar password dan pautan sokongan.
class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final Stream<AdminProfile> _me = AdminProfileService.instance.watchMe();
  final Stream<int> _pendingRequests =
  CancellationService.instance.pendingCount();
  bool _photoBusy = false;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _changePhoto() async {
    setState(() => _photoBusy = true);
    try {
      final data = await EventService.instance.pickImageBase64(
        maxWidth: 400,
        quality: 70,
      );
      if (data == null) return;
      await AdminProfileService.instance.updatePhoto(data);
      _toast('Profile photo updated.');
    } on EventException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    try {
      await AdminProfileService.instance.updatePhoto(null);
      _toast('Profile photo removed.');
    } on EventException catch (e) {
      _toast(e.message);
    }
  }

  Future<void> _editName(AdminProfile me) async {
    final controller = TextEditingController(text: me.name);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'Edit Name',
          style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          style: GoogleFonts.inter(fontSize: 14),
          decoration: _fieldDecoration('Your name'),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final value = controller.text;
    if (saved != true) return;
    try {
      await AdminProfileService.instance.updateName(value);
      _toast('Name updated.');
    } on EventException catch (e) {
      _toast(e.message);
    }
  }

  void _openChangePassword() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.adminBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBg,
      body: SafeArea(
        child: Column(
          children: [
            const AdminHeader(title: 'Profile'),
            Expanded(
              child: StreamBuilder<AdminProfile>(
                stream: _me,
                builder: (context, snap) {
                  final me = snap.data;
                  if (me == null) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.navy),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      _photoBlock(me),
                      const SizedBox(height: 24),
                      SettingsSection(
                        title: 'Account',
                        children: [
                          SettingsTile(
                            icon: LucideIcons.user,
                            title: 'Name',
                            subtitle: me.displayName,
                            trailing: const Icon(
                              LucideIcons.pencil,
                              size: 16,
                              color: AppColors.muted,
                            ),
                            onTap: () => _editName(me),
                          ),
                          SettingsTile(
                            icon: LucideIcons.idCard,
                            title: 'Admin ID',
                            subtitle: me.adminId,
                          ),
                          SettingsTile(
                            icon: LucideIcons.shieldCheck,
                            title: 'Role',
                            subtitle: 'Administrator',
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      SettingsSection(
                        title: 'Security',
                        children: [
                          SettingsTile(
                            icon: LucideIcons.lockKeyhole,
                            title: 'Change Password',
                            subtitle: 'Your current password is required',
                            onTap: _openChangePassword,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      SettingsSection(
                        title: 'Support',
                        children: [
                          StreamBuilder<int>(
                            stream: _pendingRequests,
                            builder: (context, countSnap) => SettingsTile(
                              icon: LucideIcons.inbox,
                              title: 'Cancellation Requests',
                              subtitle: 'Requests from students to cancel',
                              badge: countSnap.data,
                              onTap: () => _push(
                                const CancellationRequestsScreen(),
                              ),
                            ),
                          ),
                          SettingsTile(
                            icon: LucideIcons.lifeBuoy,
                            title: 'Help & FAQ',
                            subtitle: 'How to use MyChamp+ as an admin',
                            onTap: () => _push(const AdminHelpScreen()),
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

  Widget _photoBlock(AdminProfile me) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AdminAvatar(
              photoBase64: me.photoBase64,
              initial: me.initial,
              size: 96,
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Material(
                color: Colors.black,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _photoBusy ? null : _changePhoto,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: _photoBusy
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(
                      LucideIcons.camera,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          me.displayName,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          me.email,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 12, color: AppColors.muted),
        ),
        if (me.photoBase64 != null)
          TextButton(
            onPressed: _removePhoto,
            style: TextButton.styleFrom(foregroundColor: AppColors.badgePrivate),
            child: Text('Remove photo', style: GoogleFonts.inter(fontSize: 12)),
          ),
      ],
    );
  }
}

InputDecoration _fieldDecoration(String hint, {Widget? suffix}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: c),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 13, color: AppColors.muted),
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    suffixIcon: suffix,
    border: border(AppColors.fieldBorder),
    enabledBorder: border(AppColors.fieldBorder),
    focusedBorder: border(AppColors.ink),
  );
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AdminProfileService.instance.changePassword(
        current: _current.text,
        newPassword: _new.text,
        confirm: _confirm.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed.')),
      );
    } on EventException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String hint) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: !_show,
      autocorrect: false,
      enableSuggestions: false,
      style: GoogleFonts.inter(fontSize: 14),
      decoration: _fieldDecoration(
        hint,
        suffix: IconButton(
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(
            _show ? LucideIcons.eyeOff : LucideIcons.eye,
            size: 18,
            color: AppColors.muted,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
            Text(
              'Change Password',
              style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Use at least 8 characters with both letters and numbers.',
              style: GoogleFonts.inter(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            _field(_current, 'Current password'),
            _field(_new, 'New password'),
            _field(_confirm, 'Confirm new password'),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _error!,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.badgePrivate,
                  ),
                ),
              ),
            BlackPillButton(
              label: 'Update Password',
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}