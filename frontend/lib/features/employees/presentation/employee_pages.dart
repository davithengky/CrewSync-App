import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/query.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../data/employee_repository.dart';

Future<void> _deactivate(BuildContext context, WidgetRef ref, Employee e) async {
  final ok = await confirmDialog(context,
      title: 'Nonaktifkan karyawan?',
      message: '${e.name} tidak akan bisa login dan tidak dapat menerima jadwal baru. Riwayat transaksi tetap tersimpan.',
      confirmLabel: 'Nonaktifkan',
      danger: true);
  if (!ok) return;
  try {
    await ref.read(employeeRepoProvider).deactivate(e.id);
    ref.invalidate(employeesProvider);
    ref.invalidate(employeeDetailProvider(e.id));
    if (context.mounted) showSnack(context, '${e.name} dinonaktifkan');
  } catch (err) {
    if (context.mounted) showSnack(context, errorMessage(err), error: true);
  }
}

class EmployeesPage extends ConsumerStatefulWidget {
  const EmployeesPage({super.key});
  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  Q _q = const Q();

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user!;
    final admin = user.isAdmin;
    final st = ref.watch(employeesProvider(_q));
    final n = ref.read(employeesProvider(_q).notifier);
    final deps = ref.watch(lookupProvider('/departments')).value;
    final poss = ref.watch(lookupProvider('/positions')).value;
    String? label(List<Map<String, dynamic>>? l, String? id) {
      if (id == null || l == null) return null;
      final m = l.where((e) => '${e['id']}' == id);
      return m.isEmpty ? null : '${m.first['name']}';
    }

    return Scaffold(
      appBar: crewAppBar(admin ? 'Employees' : 'My Team'),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/employees/new').then((_) => ref.invalidate(employeesProvider)),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text('Add Employee', style: AppText.button),
            )
          : null,
      body: PagedListView<Employee>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SearchBarField(hint: 'Cari nama, kode, atau email', onChanged: (v) => setState(() => _q = _q.set('search', v))),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              FilterChipButton('Department', label(deps, _q['department_id']), () async {
                final r = await showSelectSheet<int>(context, title: 'Department', options: toOpts(deps), selected: int.tryParse(_q['department_id'] ?? ''), allowClear: true);
                if (r != null) setState(() => _q = _q.set('department_id', r.value?.toString()));
              }, onClear: () => setState(() => _q = _q.set('department_id', null))),
              FilterChipButton('Position', label(poss, _q['position_id']), () async {
                final r = await showSelectSheet<int>(context, title: 'Position', options: toOpts(poss), selected: int.tryParse(_q['position_id'] ?? ''), allowClear: true);
                if (r != null) setState(() => _q = _q.set('position_id', r.value?.toString()));
              }, onClear: () => setState(() => _q = _q.set('position_id', null))),
              FilterChipButton('Status', _q['status'] == null ? null : Fmt.humanize(_q['status']!), () async {
                final r = await showSelectSheet<String>(context, title: 'Status', allowClear: true, selected: _q['status'],
                    options: const [Opt('active', 'Active'), Opt('inactive', 'Inactive')]);
                if (r != null) setState(() => _q = _q.set('status', r.value));
              }, onClear: () => setState(() => _q = _q.set('status', null))),
            ]),
          ),
          const SizedBox(height: 12),
        ]),
        empty: EmptyState(
          icon: Icons.groups_outlined,
          title: 'Belum ada karyawan',
          message: _q.m.isEmpty ? 'Data karyawan akan tampil di sini.' : 'Tidak ada karyawan yang cocok dengan pencarian atau filter.',
          actionLabel: admin && _q.m.isEmpty ? 'Tambah karyawan' : null,
          onAction: () => context.push('/employees/new').then((_) => ref.invalidate(employeesProvider)),
        ),
        itemBuilder: (c, e) => AppCard(
          onTap: () => context.push('/employees/${e.id}').then((_) => ref.invalidate(employeesProvider)),
          child: Row(children: [
            AppAvatar(e.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: AppText.bodySemi, overflow: TextOverflow.ellipsis),
                Text('${e.code} • ${e.position?.name ?? '-'}', style: AppText.caption),
                Text(e.department?.name ?? '-', style: AppText.muted),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              StatusBadge(e.isActive ? 'active' : 'inactive', compact: true),
              if (admin)
                PopupMenuButton<String>(
                  tooltip: 'Aksi',
                  icon: const Icon(Icons.more_horiz, color: AppColors.textMuted),
                  onSelected: (v) {
                    if (v == 'view') context.push('/employees/${e.id}');
                    if (v == 'edit') context.push('/employees/${e.id}/edit').then((_) => ref.invalidate(employeesProvider));
                    if (v == 'off') _deactivate(context, ref, e);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'view', child: Text('View Detail')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (e.isActive) const PopupMenuItem(value: 'off', child: Text('Deactivate')),
                  ],
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class EmployeeDetailPage extends ConsumerWidget {
  final int id;
  const EmployeeDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeDetailProvider(id));
    final admin = ref.watch(authProvider).user?.isAdmin ?? false;
    return Scaffold(
      appBar: crewAppBar('Detail Karyawan', actions: [
        if (admin && async.hasValue)
          IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/employees/$id/edit').then((_) => ref.invalidate(employeeDetailProvider(id)))),
      ]),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(employeeDetailProvider(id).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
          children: [
            AsyncView<Employee>(
              value: async,
              onRetry: () => ref.invalidate(employeeDetailProvider(id)),
              builder: (e) => Column(children: [
                AppCard(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(children: [
                    AppAvatar(e.name, size: 84, strong: true),
                    const SizedBox(height: 14),
                    Text(e.name, style: AppText.h2, textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text('${e.position?.name ?? '-'} • ${e.code}', style: AppText.secondary),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      StatusBadge(e.isActive ? 'active' : 'inactive'),
                      InfoChip(Icons.shield_outlined, Fmt.humanize(e.role)),
                      if (e.department != null) InfoChip(Icons.apartment_rounded, e.department!.name),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: MiniStat(Icons.place_rounded, 'Lokasi kerja', e.location?.name ?? '')),
                  const SizedBox(width: 12),
                  Expanded(child: MiniStat(Icons.event_rounded, 'Bergabung', Fmt.date(e.joinDate))),
                ]),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Kontak', style: AppText.label),
                    InfoRow('Email', e.email, icon: Icons.mail_outline_rounded),
                    InfoRow('Telepon', e.phone, icon: Icons.phone_outlined),
                  ]),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Informasi pekerjaan', style: AppText.label),
                    InfoRow('Kode', e.code, icon: Icons.badge_outlined),
                    InfoRow('Departemen', e.department?.name, icon: Icons.apartment_outlined),
                    InfoRow('Jabatan', e.position?.name, icon: Icons.work_outline),
                    InfoRow('Supervisor', e.supervisor?.name, icon: Icons.supervisor_account_outlined),
                  ]),
                ),
                if (admin && e.isActive) ...[
                  const SizedBox(height: 20),
                  SecondaryButton('Nonaktifkan karyawan', icon: Icons.person_off_outlined, danger: true, onPressed: () => _deactivate(context, ref, e)),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class EmployeeFormPage extends ConsumerStatefulWidget {
  final int? id;
  const EmployeeFormPage({super.key, this.id});
  @override
  ConsumerState<EmployeeFormPage> createState() => _EmployeeFormPageState();
}

class _EmployeeFormPageState extends ConsumerState<EmployeeFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _phone = TextEditingController(), _code = TextEditingController();
  int? _dep, _pos, _loc, _sup;
  DateTime? _join;
  String _role = 'employee';
  bool _active = true, _loading = false, _saving = false;
  String? _error;
  Map<String, String> _fieldErr = {};

  bool get _edit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_edit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final e = await ref.read(employeeRepoProvider).get(widget.id!);
      _name.text = e.name;
      _email.text = e.email;
      _phone.text = e.phone ?? '';
      _code.text = e.code;
      _dep = e.department?.id;
      _pos = e.position?.id;
      _loc = e.location?.id;
      _sup = e.supervisor?.id;
      _join = e.joinDate;
      _role = e.role;
      _active = e.isActive;
    } catch (e) {
      _error = errorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _fieldErr = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final body = {
      'name': _name.text.trim(), 'email': _email.text.trim(), 'phone': _phone.text.trim(), 'employee_code': _code.text.trim(),
      'department_id': _dep, 'position_id': _pos, 'work_location_id': _loc, 'supervisor_id': _sup,
      'join_date': Fmt.iso(_join!), 'role': _role, if (_edit) 'is_active': _active,
    };
    try {
      final repo = ref.read(employeeRepoProvider);
      if (_edit) {
        await repo.update(widget.id!, body);
      } else {
        await repo.create(body);
      }
      ref.invalidate(employeesProvider);
      if (widget.id != null) ref.invalidate(employeeDetailProvider(widget.id!));
      if (!mounted) return;
      showSnack(context, _edit ? 'Data karyawan diperbarui' : 'Karyawan berhasil ditambahkan');
      context.pop();
    } on ApiException catch (e) {
      setState(() {
        _error = e.isValidation ? 'Periksa kembali isian yang ditandai.' : e.message;
        _fieldErr = {for (final k in e.errors.keys) k: e.errors[k]!.first};
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _srv(String k) => _fieldErr[k];

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authProvider).user!;
    final deps = ref.watch(lookupProvider('/departments')).value;
    final poss = ref.watch(lookupProvider('/positions')).value;
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    final emps = ref.watch(lookupProvider('/employees')).value;
    final roleOpts = [
      const Opt('employee', 'Employee'), const Opt('supervisor', 'Supervisor'),
      if (me.role == 'owner') ...[const Opt('hr', 'HR / Admin'), const Opt('owner', 'Owner')],
    ];
    return Scaffold(
      appBar: crewAppBar(_edit ? 'Edit Karyawan' : 'Tambah Karyawan'),
      bottomNavigationBar: _loading ? null : StickyActionBar(children: [PrimaryButton(_edit ? 'Simpan perubahan' : 'Tambah karyawan', loading: _saving, onPressed: _save)]),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(20), child: SkeletonList())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
                children: [
                  FormErrorBanner(_error),
                  FormSection(title: 'Informasi pribadi', children: [
                    AppTextField(label: 'Nama lengkap', required: true, controller: _name, hint: 'Nama lengkap', action: TextInputAction.next,
                        validator: (v) => _srv('name') ?? V.required('Nama lengkap')(v)),
                    AppTextField(label: 'Email', required: true, controller: _email, keyboardType: TextInputType.emailAddress, hint: 'nama@perusahaan.id',
                        validator: (v) => _srv('email') ?? V.email(v)),
                    AppTextField(label: 'Telepon', controller: _phone, keyboardType: TextInputType.phone, hint: '08xxxxxxxxxx'),
                  ]),
                  FormSection(title: 'Pekerjaan', children: [
                    AppTextField(label: 'Kode karyawan', required: true, controller: _code, hint: 'EMP-011',
                        validator: (v) => _srv('employee_code') ?? V.required('Kode karyawan')(v)),
                    SelectField<int>(label: 'Departemen', required: true, value: _dep, options: toOpts(deps), onChanged: (v) => setState(() => _dep = v),
                        validator: (v) => v == null ? 'Departemen wajib dipilih' : null),
                    SelectField<int>(label: 'Jabatan', required: true, value: _pos, options: toOpts(poss), onChanged: (v) => setState(() => _pos = v),
                        validator: (v) => v == null ? 'Jabatan wajib dipilih' : null),
                    SelectField<int>(label: 'Lokasi kerja', required: true, value: _loc, options: toOpts(locs), onChanged: (v) => setState(() => _loc = v),
                        validator: (v) => v == null ? 'Lokasi kerja wajib dipilih' : null),
                    SelectField<int>(
                        label: 'Supervisor',
                        value: _sup,
                        allowClear: true,
                        searchable: true,
                        hint: 'Tanpa supervisor',
                        options: toOpts((emps ?? []).where((e) => (e['role'] == 'supervisor' || e['role'] == 'owner') && e['id'] != widget.id).toList()),
                        onChanged: (v) => setState(() => _sup = v)),
                    DateField(label: 'Tanggal bergabung', required: true, value: _join, onChanged: (v) => setState(() => _join = v),
                        validator: (v) => v == null ? 'Tanggal bergabung wajib diisi' : null),
                  ]),
                  FormSection(title: 'Akun & akses', children: [
                    SelectField<String>(label: 'Role akun', required: true, value: _role, options: roleOpts, onChanged: (v) => setState(() => _role = v ?? 'employee')),
                    if (_edit)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Karyawan aktif', style: AppText.bodyMedium),
                          subtitle: Text('Nonaktif = tidak bisa login & tidak menerima jadwal baru', style: AppText.caption),
                          value: _active,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _active = v),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
    );
  }
}
