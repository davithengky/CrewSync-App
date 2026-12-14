import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/form_fields.dart';
import '../data/auth_provider.dart';

class LogoMark extends StatelessWidget {
  final double size;
  final bool onDark;
  const LogoMark({super.key, this.size = 64, this.onDark = false});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: onDark ? Colors.white : AppColors.navy,
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(Icons.sync_alt_rounded, size: size * 0.52, color: onDark ? AppColors.navy : Colors.white),
  );
}

class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(authProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: s.status == AuthStatus.failed
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off_rounded, color: AppColors.textMuted, size: 48),
                    const SizedBox(height: 16),
                    Text(s.error ?? 'Tidak dapat terhubung.', style: AppText.body.copyWith(color: AppColors.textPrimary), textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    PrimaryButton('Coba lagi', expand: false, accent: true, icon: Icons.refresh, onPressed: () => ref.read(authProvider.notifier).bootstrap()),
                    TextButton(
                      onPressed: () => ref.read(authProvider.notifier).logout(),
                      child: Text('Masuk dengan akun lain', style: AppText.body.copyWith(color: AppColors.textSecondary)),
                    ),
                  ]),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                    const LogoMark(size: 112),
                    const SizedBox(height: 24),
                    Text('CrewSync', style: AppText.display.copyWith(fontSize: 34, letterSpacing: -0.8)),
                    const SizedBox(height: 10),
                    Text(
                      'Platform Manajemen Shift, Absensi GPS, dan Kinerja Tim',
                      style: AppText.secondary.copyWith(fontSize: 15, height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                    ),
                  ]),
                ),
        ),
      ),
    );
  }
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _hide = true, _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(_email.text.trim(), _pw.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.firstError('email') ?? e.firstError('password') ?? e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fill(String email) {
    _email.text = email;
    _pw.text = 'password123';
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.xxl, AppSpace.pageH, AppSpace.xxl),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const LogoMark(size: 44),
                const SizedBox(width: 12),
                Text('CrewSync', style: AppText.h3),
              ]),
              const SizedBox(height: 36),
              Text('Selamat datang\nkembali', style: AppText.display.copyWith(fontSize: 32, height: 1.15, letterSpacing: -0.8)),
              const SizedBox(height: 10),
              Text('Masuk untuk melihat jadwal, absensi, dan tugas tim Anda.', style: AppText.secondary),
              const SizedBox(height: 28),
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FormErrorBanner(_error),
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    hint: 'nama@perusahaan.id',
                    keyboardType: TextInputType.emailAddress,
                    prefix: Icons.mail_outline,
                    action: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: V.email,
                  ),
                  AppTextField(
                    label: 'Password',
                    controller: _pw,
                    hint: 'Masukkan password',
                    obscure: _hide,
                    prefix: Icons.lock_outline,
                    action: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    autofillHints: const [AutofillHints.password],
                    validator: V.required('Password'),
                    suffix: IconButton(
                      tooltip: _hide ? 'Tampilkan password' : 'Sembunyikan password',
                      icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: () => context.push('/forgot-password'), child: Text('Lupa password?', style: AppText.bodySemi.copyWith(color: AppColors.primary))),
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton('Masuk', loading: _loading, onPressed: _submit),
                ]),
              ),
              if (AppConfig.useMockApi) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(AppRadius.card)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.science_outlined, size: 18, color: AppColors.info),
                      const SizedBox(width: 8),
                      Text('Mode demo (data contoh)', style: AppText.bodySemi.copyWith(color: AppColors.info)),
                    ]),
                    const SizedBox(height: 4),
                    Text('Ketuk peran untuk mengisi akun. Password: password123', style: AppText.caption),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final r in const [
                        ['Owner', 'owner@crewsync.id'],
                        ['HR', 'hr@crewsync.id'],
                        ['Supervisor', 'supervisor@crewsync.id'],
                        ['Employee', 'employee@crewsync.id'],
                      ])
                        ActionChip(
                          label: Text(r[0], style: AppText.captionMedium.copyWith(color: AppColors.navy)),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                          onPressed: () => _fill(r[1]),
                        ),
                    ]),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  String? _error, _done;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final m = await ref.read(authRepositoryProvider).forgot(_email.text.trim());
      if (mounted) setState(() => _done = m ?? 'Permintaan reset password dikirim.');
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: crewAppBar('Forgot Password'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.pageH),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 12),
              Text('Atur ulang password', style: AppText.h1),
              const SizedBox(height: 8),
              Text('Masukkan email akun Anda. Kami akan mengirim tautan untuk membuat password baru.', style: AppText.secondary),
              const SizedBox(height: 28),
              if (_done != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(AppRadius.input)),
                  child: Row(children: [
                    const Icon(Icons.mark_email_read_outlined, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_done!, style: AppText.body.copyWith(color: AppColors.success))),
                  ]),
                ),
              FormErrorBanner(_error),
              AppTextField(label: 'Email', controller: _email, hint: 'nama@perusahaan.id', keyboardType: TextInputType.emailAddress, prefix: Icons.mail_outline, validator: V.email),
              const SizedBox(height: 4),
              PrimaryButton('Kirim tautan reset', loading: _loading, onPressed: _submit),
              const SizedBox(height: 12),
              SecondaryButton('Back to Login', onPressed: () => context.pop()),
            ]),
          ),
        ),
      ),
    );
  }
}