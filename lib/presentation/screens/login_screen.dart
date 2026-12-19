import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/content_filter.dart';
import '../../core/utils/error_message.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/about_sheet.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authRepo});

  final AuthRepository authRepo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isRegister = false;
  bool _obscure = true;
  bool _submitting = false;

  @override
  void dispose() {
    _storeCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    try {
      if (_isRegister) {
        final res = await widget.authRepo.signUp(
          storeName: _storeCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
        if (!mounted) return;
        if (res.session == null) {
          _showSnack(
            'Akun dibuat! Cek email kamu untuk konfirmasi lalu silakan masuk.',
          );
          setState(() => _isRegister = false);
        }
      } else {
        await widget.authRepo.signIn(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }
    } catch (e) {
      if (mounted) _showSnack(friendlyError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnack('Masukkan email kamu terlebih dahulu di kolom Email.');
      return;
    }
    try {
      await widget.authRepo.resetPassword(email);
      if (mounted) {
        _showSnack('Tautan reset password dikirim ke $email.');
      }
    } catch (e) {
      if (mounted) _showSnack(friendlyError(e));
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand header
                    const Center(
                      child: FrostLogoButton(
                        size: 64,
                        iconSize: 34,
                        borderRadius: AppRadius.lg,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      AppInfo.appName,
                      style: AppText.displayMobile(
                        context,
                        color: palette.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Kelola stok, rekap order WA, dan jadwal restock',
                      style: AppText.bodyMd(context),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Form Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: palette.surfaceLowest,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: palette.outlineVariant),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    _isRegister
                                        ? 'Daftar Akun Penjual'
                                        : 'Masuk Akun Penjual',
                                    style: AppText.headlineMd(context),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _submitting
                                      ? null
                                      : () => setState(
                                          () => _isRegister = !_isRegister,
                                        ),
                                  child: Text(_isRegister ? 'Masuk' : 'Daftar'),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            if (_isRegister) ...[
                              TextFormField(
                                controller: _storeCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Nama Toko',
                                  hintText: 'Contoh: Dapur Beku Bu Sari',
                                  prefixIcon: Icon(Icons.storefront_outlined),
                                ),
                                validator: (v) {
                                  if (!_isRegister) return null;
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Nama toko wajib diisi';
                                  }
                                  return ContentFilter.validateCustomerFacingText(
                                    v,
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],

                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'nama@email.com',
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                              validator: (v) {
                                if (v == null || !v.trim().contains('@')) {
                                  return 'Masukkan email yang valid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                hintText: _isRegister
                                    ? 'Minimal 6 karakter'
                                    : 'Masukkan password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.length < 6) {
                                  return 'Password minimal 6 karakter';
                                }
                                return null;
                              },
                            ),

                            if (!_isRegister)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _submitting
                                      ? null
                                      : _forgotPassword,
                                  child: const Text('Lupa Password?'),
                                ),
                              )
                            else
                              const SizedBox(height: AppSpacing.lg),

                            FilledButton.icon(
                              onPressed: _submitting ? null : _submit,
                              icon: _submitting
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: palette.onPrimary,
                                      ),
                                    )
                                  : Icon(
                                      _isRegister
                                          ? Icons.person_add_outlined
                                          : Icons.login,
                                    ),
                              label: Text(
                                _isRegister
                                    ? 'Daftar Akun Penjual'
                                    : 'Masuk Saja',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 16,
                          color: palette.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Aplikasi order dan penyimpan data stok',
                          style: AppText.labelMd(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
