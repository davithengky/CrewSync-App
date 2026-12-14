import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/query.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../../dashboard/data/dashboard_provider.dart';
import '../data/leave_repository.dart';

void _refresh(WidgetRef ref) {
  ref.invalidate(leaveListProvider);
  ref.invalidate(dashboardProvider);
}

class LeavePage extends ConsumerWidget {
  const LeavePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider).user!;
    final approver = u.role != 'employee' && u.isApprover;
    final tabs = <Widget>[
      if (approver) const _LeaveList(mine: false),
      const _LeaveList(mine: true),
    ];
    final labels = [if (approver) 'Approvals', 'My Requests'];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: crewAppBar(approver ? 'Leave' : 'Leave Request',
            bottom: tabs.length > 1 ? crewTabBar(labels) : null),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/leave/new').then((_) => _refresh(ref)),
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: Text('New Request', style: AppText.button),
        ),
        body: tabs.length > 1 ? TabBarView(children: tabs) : tabs.first,
      ),
    );
  }
}

class _LeaveList extends ConsumerStatefulWidget {
  final bool mine;
  const _LeaveList({required this.mine});
  @override
  ConsumerState<_LeaveList> createState() => _LeaveListState();
}

class _LeaveListState extends ConsumerState<_LeaveList> with AutomaticKeepAliveClientMixin {
  Q _f = const Q();
  DateTimeRange? _range;

  @override
  bool get wantKeepAlive => true;

  Q get _q => Q({..._f.m, if (widget.mine) 'mine': '1'});

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final st = ref.watch(leaveListProvider(_q));
    final n = ref.read(leaveListProvider(_q).notifier);
    final types = ref.watch(leaveTypesProvider).value ?? [];
    String? typeLabel() {
      final id = _f['leave_type_id'];
      final m = types.where((t) => '${t.id}' == id);
      return m.isEmpty ? null : m.first.name;
    }

    return PagedListView<LeaveRequest>(
      state: st,
      onRefresh: n.refresh,
      onLoadMore: n.loadMore,
      header: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            FilterChipButton('Status', _f['status'] == null ? null : Fmt.humanize(_f['status']!), () async {
              final r = await showSelectSheet<String>(context, title: 'Status', allowClear: true, selected: _f['status'],
                  options: const [Opt('pending', 'Pending'), Opt('approved', 'Approved'), Opt('rejected', 'Rejected'), Opt('cancelled', 'Cancelled')]);
              if (r != null) setState(() => _f = _f.set('status', r.value));
            }, onClear: () => setState(() => _f = _f.set('status', null))),
            FilterChipButton('Jenis', typeLabel(), () async {
              final r = await showSelectSheet<int>(context, title: 'Jenis', allowClear: true, selected: int.tryParse(_f['leave_type_id'] ?? ''),
                  options: types.map((t) => Opt<int>(t.id, t.name)).toList());
              if (r != null) setState(() => _f = _f.set('leave_type_id', r.value?.toString()));
            }, onClear: () => setState(() => _f = _f.set('leave_type_id', null))),
            FilterChipButton('Tanggal', _range == null ? null : Fmt.range(_range!.start, _range!.end), () async {
              final r = await showDateRangePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 365)), initialDateRange: _range);
              if (r != null) {
                setState(() {
                  _range = r;
                  _f = _f.set('from', Fmt.iso(r.start)).set('to', Fmt.iso(r.end));
                });
              }
            }, onClear: () => setState(() {
                  _range = null;
                  _f = _f.set('from', null).set('to', null);
                })),
          ]),
        ),
      ),
      empty: EmptyState(
        icon: Icons.beach_access_outlined,
        title: widget.mine ? 'Belum ada pengajuan' : 'Tidak ada pengajuan',
        message: widget.mine ? 'Ajukan izin, sakit, atau cuti dari tombol di bawah.' : 'Pengajuan dari tim yang perlu Anda proses akan muncul di sini.',
      ),
      itemBuilder: (c, l) => AppCard(
        onTap: () => context.push('/leave/${l.id}').then((_) => _refresh(ref)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (!widget.mine) ...[AppAvatar(l.employee.name, size: 38), const SizedBox(width: 10)],
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.mine ? (l.type?.name ?? '-') : l.employee.name, style: AppText.bodySemi),
              Text(widget.mine ? Fmt.range(l.startDate, l.endDate) : '${l.type?.name ?? '-'} • ${l.days} hari', style: AppText.caption),
            ])),
            StatusBadge(l.status, compact: true),
          ]),
          const SizedBox(height: 8),
          Text(l.reason, style: AppText.secondary, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (!widget.mine) Padding(padding: const EdgeInsets.only(top: 4), child: Text(Fmt.range(l.startDate, l.endDate), style: AppText.muted)),
        ]),
      ),
    );
  }
}

class LeaveDetailPage extends ConsumerWidget {
  final int id;
  const LeaveDetailPage({super.key, required this.id});

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() fn, String ok) async {
    try {
      await fn();
      ref.invalidate(leaveDetailProvider(id));
      _refresh(ref);
      if (context.mounted) showSnack(context, ok);
    } catch (e) {
      if (context.mounted) showSnack(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(leaveDetailProvider(id));
    final u = ref.watch(authProvider).user!;
    final repo = ref.read(leaveRepoProvider);
    return Scaffold(
      appBar: crewAppBar('Leave Detail'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(leaveDetailProvider(id).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.pageH),
          children: [
            AsyncView<LeaveRequest>(
              value: async,
              onRetry: () => ref.invalidate(leaveDetailProvider(id)),
              builder: (l) {
                final isOwn = l.employee.id == (u.employeeId ?? u.id);
                final canReview = !isOwn && u.isApprover && l.status == 'pending';
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        AppAvatar(l.employee.name, size: 42),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.employee.name, style: AppText.bodySemi),
                          Text(l.type?.name ?? '-', style: AppText.caption),
                        ])),
                        StatusBadge(l.status),
                      ]),
                      const SizedBox(height: 18),
                      StatusStepper(
                        steps: const ['Diajukan', 'Ditinjau', 'Keputusan'],
                        current: l.status == 'pending' ? 1 : 2,
                        failed: l.status == 'rejected' || l.status == 'cancelled',
                      ),
                      const Divider(height: 28, color: AppColors.border),
                      InfoRow('Periode', Fmt.range(l.startDate, l.endDate), icon: Icons.event_outlined),
                      InfoRow('Durasi', '${l.days} hari', icon: Icons.timelapse),
                      InfoRow('Alasan', l.reason, icon: Icons.notes),
                      InfoRow('Lampiran', l.attachmentName ?? 'Tidak ada', icon: Icons.attach_file),
                      InfoRow('Diajukan', Fmt.dateTime(l.createdAt), icon: Icons.send_outlined),
                    ]),
                  ),
                  if (l.reviewer != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Keputusan', style: AppText.label),
                        InfoRow('Oleh', l.reviewer, icon: Icons.verified_user_outlined),
                        InfoRow('Waktu', Fmt.dateTime(l.reviewedAt), icon: Icons.schedule),
                        InfoRow('Catatan', l.reviewNote, icon: Icons.comment_outlined),
                      ]),
                    ),
                  ],
                  if (canReview) ...[
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(
                        child: SecondaryButton('Reject', icon: Icons.close, danger: true, onPressed: () async {
                          final note = await reasonDialog(context, title: 'Tolak pengajuan', label: 'Alasan penolakan', confirmLabel: 'Tolak', danger: true);
                          if (note != null && context.mounted) _run(context, ref, () => repo.reject(id, note), 'Pengajuan ditolak');
                        }),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton('Approve', icon: Icons.check, onPressed: () async {
                          final note = await reasonDialog(context, title: 'Setujui pengajuan', label: 'Catatan (opsional)', requiredField: false, confirmLabel: 'Approve');
                          if (note != null && context.mounted) _run(context, ref, () => repo.approve(id, note), 'Pengajuan disetujui');
                        }),
                      ),
                    ]),
                  ],
                  if (isOwn && l.status == 'pending') ...[
                    const SizedBox(height: 24),
                    SecondaryButton('Cancel Request', icon: Icons.block, danger: true, onPressed: () async {
                      final ok = await confirmDialog(context, title: 'Batalkan pengajuan?', message: 'Pengajuan ini akan dibatalkan dan tidak diproses.', confirmLabel: 'Batalkan', danger: true);
                      if (ok && context.mounted) _run(context, ref, () => repo.cancel(id), 'Pengajuan dibatalkan');
                    }),
                  ],
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class LeaveFormPage extends ConsumerStatefulWidget {
  const LeaveFormPage({super.key});
  @override
  ConsumerState<LeaveFormPage> createState() => _LeaveFormPageState();
}

class _LeaveFormPageState extends ConsumerState<LeaveFormPage> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  int? _type;
  DateTime? _start, _end;
  XFile? _file;
  int _fileSize = 0;
  bool _saving = false;
  String? _error, _fileError;
  Map<String, String> _srv = {};

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 85);
    if (f == null) return;
    final size = await f.length();
    final ext = f.name.split('.').last.toLowerCase();
    setState(() {
      if (!AppConfig.allowedUploadExt.contains(ext)) {
        _fileError = 'Format tidak didukung. Gunakan JPG, PNG, atau WEBP.';
      } else if (size > AppConfig.maxUploadBytes) {
        _fileError = 'Ukuran ${Fmt.bytes(size)} melebihi batas 5 MB.';
      } else {
        _file = f;
        _fileSize = size;
        _fileError = null;
      }
    });
  }

  Future<void> _save(List<LeaveType> types) async {
    setState(() => _srv = {});
    final t = types.where((x) => x.id == _type).firstOrNull;
    if (t != null && t.requiresAttachment && _file == null) {
      setState(() => _fileError = 'Jenis ini wajib melampirkan dokumen pendukung.');
    }
    if (!_form.currentState!.validate() || (t != null && t.requiresAttachment && _file == null)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(leaveRepoProvider).create({
        'leave_type_id': _type, 'start_date': Fmt.iso(_start!), 'end_date': Fmt.iso(_end!), 'reason': _reason.text.trim(),
      }, filePath: _file?.path, fileName: _file?.name);
      _refresh(ref);
      if (!mounted) return;
      showSnack(context, 'Pengajuan berhasil dikirim');
      context.pop();
    } on ApiException catch (e) {
      setState(() {
        _error = e.isValidation ? 'Periksa kembali isian yang ditandai.' : e.message;
        _srv = {for (final k in e.errors.keys) k: e.errors[k]!.first};
        _fileError = _srv['attachment'] ?? _fileError;
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(leaveTypesProvider).value ?? [];
    final t = types.where((x) => x.id == _type).firstOrNull;
    return Scaffold(
      appBar: crewAppBar('Ajukan Izin / Cuti'),
      bottomNavigationBar: StickyActionBar(children: [PrimaryButton('Kirim pengajuan', icon: Icons.send_rounded, loading: _saving, onPressed: () => _save(types))]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
          children: [
            FormErrorBanner(_error),
            FormSection(title: 'Jenis & periode', children: [
              SelectField<int>(
                label: 'Jenis pengajuan', required: true, value: _type,
                options: types.map((e) => Opt<int>(e.id, e.name, e.requiresAttachment ? 'Wajib lampiran' : null)).toList(),
                onChanged: (v) => setState(() => _type = v),
                validator: (v) => _srv['leave_type_id'] ?? (v == null ? 'Jenis pengajuan wajib dipilih' : null),
              ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: DateField(label: 'Mulai', required: true, value: _start, first: DateTime.now().subtract(const Duration(days: 30)),
                      onChanged: (v) => setState(() {
                            _start = v;
                            if (_end != null && v != null && _end!.isBefore(v)) _end = v;
                          }),
                      validator: (v) => v == null ? 'Wajib diisi' : null),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DateField(label: 'Selesai', required: true, value: _end, first: _start ?? DateTime.now().subtract(const Duration(days: 30)),
                      onChanged: (v) => setState(() => _end = v),
                      validator: (v) => _srv['end_date'] ?? (v == null ? 'Wajib diisi' : null)),
                ),
              ]),
            ]),
            FormSection(title: 'Alasan', children: [
              AppTextField(label: 'Alasan', required: true, controller: _reason, maxLines: 4, hint: 'Jelaskan alasan pengajuan', validator: (v) => _srv['reason'] ?? V.required('Alasan')(v)),
            ]),
            FormSection(
              title: 'Lampiran',
              subtitle: t?.requiresAttachment == true ? 'Wajib untuk jenis ini. JPG/PNG/WEBP, maks. 5 MB.' : 'Opsional. JPG/PNG/WEBP, maks. 5 MB.',
              children: [
                FieldShell(
                  label: 'Dokumen pendukung',
                  required: t?.requiresAttachment == true,
                  error: _fileError,
                  child: _file == null
                      ? SecondaryButton('Pilih foto dokumen', icon: Icons.attach_file_rounded, onPressed: _pick)
                      : Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            const Icon(Icons.image_outlined, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_file!.name, style: AppText.bodyMedium, overflow: TextOverflow.ellipsis),
                              Text(Fmt.bytes(_fileSize), style: AppText.caption),
                            ])),
                            IconButton(tooltip: 'Hapus lampiran', icon: const Icon(Icons.close), onPressed: () => setState(() => _file = null)),
                          ]),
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
