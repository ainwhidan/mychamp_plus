import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_colors.dart';
import '../services/auth_service.dart';
import '../widgets/brand.dart';
import 'home_placeholder.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  static const Color _background = Color(0xFFDDDDDD);

  final _formKey = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final role = await AuthService.instance.signInWithEmail(
        email: AuthService.adminEmailFromId(_id.text),
        password: _password.text,
        role: UserRole.admin,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => HomePlaceholder(role: role)),
            (_) => false,
      );
    } on AuthException catch (e) {
      final message = e.message == 'Email or password is incorrect.'
          ? 'ID or password is incorrect.'
          : e.message;
      if (mounted) _toast(message);
    } catch (_) {
      if (mounted) _toast('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final input = _id.text.trim();
    if (!input.contains('@')) {
      _toast('Please contact the system administrator to reset your password.');
      return;
    }
    try {
      await AuthService.instance.sendPasswordReset(input);
      if (mounted) _toast('Password reset link sent to $input');
    } on AuthException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  String? _validateId(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'ID Number is required';
    if (!value.contains('@') && !RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(value)) {
      return 'ID can only contain letters and numbers';
    }
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Minimum 6 characters';
    return null;
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(4),
    borderSide: BorderSide(color: color),
  );

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    const grey = Color(0xFFBDBDBD);
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9A9A9A)),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: _border(grey),
      enabledBorder: _border(grey),
      focusedBorder: _border(AppColors.navy),
      errorBorder: _border(Colors.red.shade700),
      focusedErrorBorder: _border(Colors.red.shade700),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 6),
    child: Text(
      text,
      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Stack(
          children: [
            // Ellipse kuning
            const Positioned(
              top: 150,
              left: -4,
              right: -4,
              height: 232,
              child: ClipOval(child: ColoredBox(color: AppColors.cream)),
            ),
            // Logo UPSI
            Positioned(
              top: 250,
              left: 20,
              child: Image.asset('assets/images/upsi_logo.png', width: 90),
            ),
            // Tajuk
            const Positioned(top: 222, right: 52, child: BrandTitle(fontSize: 44)),
            Positioned(
              top: 318,
              right: 52,
              child: Text(
                'Login to view your dashboard',
                style: GoogleFonts.inter(fontSize: 12.5),
              ),
            ),
            // Kad login
            Column(
              children: [
                const SizedBox(height: 382),
                Container(
                  margin: const EdgeInsets.fromLTRB(36, 0, 36, 40),
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 30),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Hi, Welcome Back!',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Admin Login',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(fontSize: 12),
                        ),
                        const SizedBox(height: 18),
                        _label('ID Number'),
                        TextFormField(
                          controller: _id,
                          enabled: !_loading,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          textCapitalization: TextCapitalization.characters,
                          validator: _validateId,
                          decoration: _decoration('Enter your ID'),
                        ),
                        const SizedBox(height: 18),
                        _label('Password'),
                        TextFormField(
                          controller: _password,
                          enabled: !_loading,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: _validatePassword,
                          decoration: _decoration(
                            'Enter your password',
                            suffix: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                                size: 20,
                                color: const Color(0xFF6B6B6B),
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _loading ? null : _forgotPassword,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.navy,
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Forgot Password?',
                              style: GoogleFonts.inter(fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _loading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              disabledBackgroundColor:
                              AppColors.navy.withValues(alpha: 0.85),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(color: Colors.black, width: 1),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                                : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Login',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(LucideIcons.logIn, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}