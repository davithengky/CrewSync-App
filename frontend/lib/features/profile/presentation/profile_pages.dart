import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../auth/data/auth_provider.dart';
import '../../notifications/presentation/notification_page.dart';

const _appVersion = '1.0.0';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider).user;
    if (u == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: crewAppBar('Profile', actions: const [BellButton()]),
      body: RefreshIndicator(
        onRefresh: () => ref.read(authProvider.notifier).refreshUser(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
          children: [
            _Header(u),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: MiniStat(Icons.apartment_rounded, 'Departemen', u.department?.name ?? '')),
              const SizedBox(width: 12),
              Expanded(child: MiniStat(Icons.place_rounded, 'Lokasi kerja', u.location?.name ?? '')),
            ]),
            const SizedBox(height: 24),
            SettingsGroup(title: 'Akun', items: [
              SettingsTile(Icons.person_outline_rounded, 'Edit profil', subtitle: 'Nama dan nomor telepon', onTap: () => context.push('/profile/edit')),
              SettingsTile(Icons.lock_outline_rounded, 'Ubah password', subtitle: 'Gunakan password yang kuat', onTap: () => context.push('/profile/password')),
            ]),
            SettingsGroup(title: 'Pekerjaan', items: [
              SettingsTile(Icons.event_note_rounded, u.role == 'employee' || !u.isApprover ? 'Pengajuan izin & cuti' : 'Persetujuan izin & cuti', onTap: () => context.push('/leave')),
              SettingsTile(Icons.fact_check_outlined, 'Koreksi absensi', subtitle: 'Ajukan atau tinjau koreksi jam absensi', onTap: () => context.push('/attendance/corrections')),
              SettingsTile(Icons.emoji_events_outlined, 'Kinerja', onTap: () => context.push('/performance')),
              SettingsTile(Icons.notifications_none_rounded, 'Notifikasi', onTap: () => context.push('/notifications')),
            ]),
            SettingsGroup(title: 'Aplikasi', items: [
              SettingsTile(Icons.info_outline_rounded, 'Tentang CrewSync', subtitle: 'Versi $_appVersion', onTap: () => showAboutDialog(context: context, applicationName: 'CrewSync', applicationVersion: _appVersion, applicationLegalese: 'Workforce Management')),
              if (AppConfig.useMockApi)
                SettingsTile(Icons.science_outlined, 'Mode demo aktif', subtitle: 'Memakai data contoh; data hilang saat app ditutup',
                    trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(99)), child: Text('DEMO', style: AppText.captionMedium.copyWith(color: AppColors.info, fontWeight: FontWeight.w700)))),
            ]),
            SettingsGroup(items: [
              SettingsTile(Icons.logout_rounded, 'Keluar', danger: true, onTap: () async {
                final ok = await confirmDialog(context, title: 'Keluar dari CrewSync?', message: 'Anda perlu login kembali untuk mengakses aplikasi.', confirmLabel: 'Keluar', danger: true);
                if (ok) await ref.read(authProvider.notifier).logout();
              }),
            ]),
            Center(child: Text('CrewSync v$_appVersion', style: AppText.muted)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final UserProfile u;
  const _Header(this.u);
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(children: [
          AppAvatar(u.name, size: 88, strong: true),
          const SizedBox(height: 14),
          Text(u.name, style: AppText.h2, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('${u.position?.name ?? u.roleLabel}${u.code == null ? '' : ' • ${u.code}'}', style: AppText.secondary, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: AppColors.softIndigo, borderRadius: BorderRadius.circular(99)),
            child: Text(u.roleLabel, style: AppText.captionMedium.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
          ),
          const Divider(height: 28, color: AppColors.border),
          Row(children: [
            const Icon(Icons.mail_outline_rounded, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(child: Text(u.email, style: AppText.body, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.phone_outlined, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 10),
            Expanded(child: Text((u.phone ?? '').isEmpty ? 'Belum diisi' : u.phone!, style: AppText.body)),
          ]),
        ]),
      );
}

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});
  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: ref.read(authProvider).user?.name);
  late final _phone = TextEditingController(text: ref.read(authProvider).user?.phone ?? '');
  late final _email = TextEditingController(text: ref.read(authProvider).user?.email);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).updateProfile(_name.text.trim(), _phone.text.trim());
      await ref.read(authProvider.notifier).refreshUser();
      if (!mounted) return;
      showSnack(context, 'Profil berhasil diperbarui');
      context.pop();
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(authProvider).user!;
    return Scaffold(
      appBar: crewAppBar('Edit Profil'),
      bottomNavigationBar: StickyActionBar(children: [PrimaryButton('Simpan perubahan', loading: _saving, onPressed: _save)]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24), children: [
          Center(child: Padding(padding: const EdgeInsets.only(bottom: 20), child: AppAvatar(u.name, size: 84, strong: true))),
          FormErrorBanner(_error),
          FormSection(title: 'Data pribadi', children: [
            AppTextField(label: 'Nama lengkap', required: true, controller: _name, validator: V.required('Nama')),
            AppTextField(label: 'Nomor telepon', controller: _phone, keyboardType: TextInputType.phone, hint: '08xxxxxxxxxx'),
          ]),
          FormSection(title: 'Dikelola HR', subtitle: 'Hubungi HR/Owner untuk mengubah data ini.', children: [
            AppTextField(label: 'Email', controller: _email, enabled: false),
          ]),
        ]),
      ),
    );
  }
}

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _cur = TextEditingController(), _new = TextEditingController(), _conf = TextEditingController();
  bool _saving = false, _hide = true;
  String? _error;
  Map<String, String> _srv = {};

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _conf.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _srv = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).changePassword(_cur.text, _new.text, _conf.text);
      if (!mounted) return;
      showSnack(context, 'Password berhasil diubah');
      context.pop();
    } on ApiException catch (e) {
      setState(() {
        _error = e.isValidation ? null : e.message;
        _srv = {for (final k in e.errors.keys) k: e.errors[k]!.first};
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
        tooltip: _hide ? 'Tampilkan' : 'Sembunyikan',
        icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        onPressed: () => setState(() => _hide = !_hide));
    return Scaffold(
      appBar: crewAppBar('Ubah Password'),
      bottomNavigationBar: StickyActionBar(children: [PrimaryButton('Perbarui password', loading: _saving, onPressed: _save)]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24), children: [
          FormErrorBanner(_error),
          FormSection(title: 'Verifikasi', children: [
            AppTextField(label: 'Password saat ini', controller: _cur, obscure: _hide, suffix: eye, validator: (v) => _srv['current_password'] ?? V.required('Password saat ini')(v)),
          ]),
          FormSection(title: 'Password baru', subtitle: 'Minimal 8 karakter.', children: [
            AppTextField(label: 'Password baru', controller: _new, obscure: _hide, validator: (v) => _srv['password'] ?? V.password(v)),
            AppTextField(label: 'Konfirmasi password baru', controller: _conf, obscure: _hide, validator: (v) => _srv['password_confirmation'] ?? (v != _new.text ? 'Konfirmasi password tidak cocok' : null)),
          ]),
        ]),
      ),
    );
  }
}
