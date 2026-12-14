import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/calendar.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../../dashboard/data/dashboard_provider.dart';
import '../data/schedule_repository.dart';

class ScheduleCard extends StatelessWidget {
  final Schedule s;
  final bool showEmployee;
  const ScheduleCard(this.s, {super.key, required this.showEmployee});
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.push('/schedules/${s.id}'),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(Fmt.time(s.startAt), style: AppText.bodySemi.copyWith(color: AppColors.primaryDark)),
              Container(width: 1, height: 10, color: AppColors.primary.withOpacity(0.4), margin: const EdgeInsets.symmetric(vertical: 2)),
              Text(Fmt.time(s.endAt), style: AppText.bodySemi.copyWith(color: AppColors.primaryDark)),
              if (s.overnight) Text('+1 hari', style: AppText.muted.copyWith(fontSize: 10)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(showEmployee ? s.employee.name : (s.shift?.name ?? 'Shift'), style: AppText.bodySemi),
              if (showEmployee) Text(s.shift?.name ?? 'Shift', style: AppText.caption),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.place_outlined, size: 14, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Expanded(child: Text(s.location?.name ?? '-', style: AppText.caption, overflow: TextOverflow.ellipsis)),
              ]),
            ]),
          ),
          StatusBadge(s.status, compact: true),
        ]),
      );
}

class SchedulesPage extends ConsumerStatefulWidget {
  const SchedulesPage({super.key});
  @override
  ConsumerState<SchedulesPage> createState() => _SchedulesPageState();
}

class _SchedulesPageState extends ConsumerState<SchedulesPage> {
  String _view = 'week';
  DateTime _anchor = DateUtils.dateOnly(DateTime.now());
  Q _f = const Q();

  Q get _range {
    final from = _view == 'week' ? WeekStrip.monday(_anchor) : DateTime(_anchor.year, _anchor.month, 1);
    final to = _view == 'week' ? from.add(const Duration(days: 6)) : DateTime(_anchor.year, _anchor.month + 1, 0);
    return Q({..._f.m, 'from': Fmt.iso(from), 'to': Fmt.iso(to)});
  }

  void _shift(int dir) => setState(() {
        _anchor = _view == 'week' ? _anchor.add(Duration(days: 7 * dir)) : DateTime(_anchor.year, _anchor.month + dir, 1);
      });

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(authProvider).user!;
    final admin = u.isAdmin;
    final async = ref.watch(schedulesRangeProvider(_range));
    final deps = ref.watch(lookupProvider('/departments')).value;
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    final emps = u.role == 'employee' ? null : ref.watch(lookupProvider('/employees')).value;
    String? label(List<Map<String, dynamic>>? l, String? id) {
      if (id == null || l == null) return null;
      final m = l.where((e) => '${e['id']}' == id);
      return m.isEmpty ? null : '${m.first['name']}';
    }

    final title = _view == 'week'
        ? '${Fmt.date(WeekStrip.monday(_anchor))} – ${Fmt.date(WeekStrip.monday(_anchor).add(const Duration(days: 6)))}'
        : Fmt.monthYear(_anchor);

    return Scaffold(
      appBar: crewAppBar(u.role == 'employee' ? 'My Schedule' : 'Schedules'),
      floatingActionButton: admin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/schedules/new').then((_) => ref.invalidate(schedulesRangeProvider)),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text('Create Schedule', style: AppText.button),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(schedulesRangeProvider(_range).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.md, AppSpace.pageH, 100),
          children: [
            Row(children: [
              IconButton(tooltip: 'Sebelumnya', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
              Expanded(child: Text(title, style: AppText.bodySemi, textAlign: TextAlign.center)),
              IconButton(tooltip: 'Berikutnya', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
              TextButton(onPressed: () => setState(() => _anchor = DateUtils.dateOnly(DateTime.now())), child: const Text('Hari ini')),
            ]),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.textSecondary,
                  selectedBackgroundColor: AppColors.navy,
                  selectedForegroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.border),
                ),
                segments: const [ButtonSegment(value: 'week', label: Text('Week')), ButtonSegment(value: 'month', label: Text('Month'))],
                selected: {_view},
                onSelectionChanged: (v) => setState(() => _view = v.first),
              ),
            ),
            if (u.role != 'employee') ...[
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  FilterChipButton('Employee', label(emps, _f['employee_id']), () async {
                    final r = await showSelectSheet<int>(context, title: 'Employee', options: toOpts(emps), searchable: true, selected: int.tryParse(_f['employee_id'] ?? ''), allowClear: true);
                    if (r != null) setState(() => _f = _f.set('employee_id', r.value?.toString()));
                  }, onClear: () => setState(() => _f = _f.set('employee_id', null))),
                  if (admin) ...[
                    FilterChipButton('Location', label(locs, _f['location_id']), () async {
                      final r = await showSelectSheet<int>(context, title: 'Location', options: toOpts(locs), selected: int.tryParse(_f['location_id'] ?? ''), allowClear: true);
                      if (r != null) setState(() => _f = _f.set('location_id', r.value?.toString()));
                    }, onClear: () => setState(() => _f = _f.set('location_id', null))),
                    FilterChipButton('Department', label(deps, _f['department_id']), () async {
                      final r = await showSelectSheet<int>(context, title: 'Department', options: toOpts(deps), selected: int.tryParse(_f['department_id'] ?? ''), allowClear: true);
                      if (r != null) setState(() => _f = _f.set('department_id', r.value?.toString()));
                    }, onClear: () => setState(() => _f = _f.set('department_id', null))),
                  ],
                  FilterChipButton('Status', _f['status'] == null ? null : Fmt.humanize(_f['status']!), () async {
                    final r = await showSelectSheet<String>(context, title: 'Status', allowClear: true, selected: _f['status'], options: [
                      const Opt('published', 'Published'), if (admin) const Opt('draft', 'Draft'), const Opt('cancelled', 'Cancelled'), const Opt('completed', 'Completed'),
                    ]);
                    if (r != null) setState(() => _f = _f.set('status', r.value));
                  }, onClear: () => setState(() => _f = _f.set('status', null))),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            AsyncView<List<Schedule>>(
              value: async,
              onRetry: () => ref.invalidate(schedulesRangeProvider(_range)),
              builder: (list) {
                final counts = <String, int>{};
                for (final s in list) {
                  final k = Fmt.iso(s.workDate);
                  counts[k] = (counts[k] ?? 0) + 1;
                }
                final day = list.where((s) => DateUtils.isSameDay(s.workDate, _anchor)).toList();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _view == 'week'
                      ? WeekStrip(anchor: _anchor, counts: counts, onSelect: (d) => setState(() => _anchor = d))
                      : AppCard(padding: const EdgeInsets.all(8), child: MonthGrid(month: _anchor, selected: _anchor, counts: counts, onSelect: (d) => setState(() => _anchor = d))),
                  const SizedBox(height: 20),
                  Text(Fmt.dateLong(_anchor), style: AppText.h3.copyWith(fontSize: 16)),
                  const SizedBox(height: 12),
                  if (day.isEmpty)
                    EmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'Belum ada jadwal',
                      message: 'Tidak ada jadwal pada tanggal ini.',
                      actionLabel: admin ? 'Buat jadwal' : null,
                      onAction: () => context.push('/schedules/new').then((_) => ref.invalidate(schedulesRangeProvider)),
                    )
                  else
                    for (final s in day) Padding(padding: const EdgeInsets.only(bottom: 12), child: ScheduleCard(s, showEmployee: u.role != 'employee')),
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ScheduleDetailPage extends ConsumerWidget {
  final int id;
  const ScheduleDetailPage({super.key, required this.id});

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() fn, String ok) async {
    try {
      await fn();
      ref.invalidate(scheduleDetailProvider(id));
      ref.invalidate(schedulesRangeProvider);
      ref.invalidate(dashboardProvider);
      if (context.mounted) showSnack(context, ok);
    } catch (e) {
      if (context.mounted) showSnack(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(scheduleDetailProvider(id));
    final admin = ref.watch(authProvider).user?.isAdmin ?? false;
    final repo = ref.read(scheduleRepoProvider);
    return Scaffold(
      appBar: crewAppBar('Schedule Detail'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(scheduleDetailProvider(id).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.pageH),
          children: [
            AsyncView<Schedule>(
              value: async,
              onRetry: () => ref.invalidate(scheduleDetailProvider(id)),
              builder: (s) {
                final editable = admin && (s.status == 'draft' || s.status == 'published');
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(Fmt.dateLong(s.workDate), style: AppText.h3)),
                        StatusBadge(s.status),
                      ]),
                      const SizedBox(height: 4),
                      Text('${s.shift?.name ?? 'Shift'} • ${s.timeRange}', style: AppText.secondary),
                      const Divider(height: 28, color: AppColors.border),
                      InfoRow('Employee', s.employee.name, icon: Icons.person_outline),
                      InfoRow('Shift', s.shift?.name, icon: Icons.schedule),
                      InfoRow('Work Location', s.location?.name, icon: Icons.place_outlined),
                      InfoRow('Work Date', Fmt.date(s.workDate), icon: Icons.event_outlined),
                      InfoRow('Start At', Fmt.dateTime(s.startAt), icon: Icons.play_arrow_outlined),
                      InfoRow('End At', Fmt.dateTime(s.endAt), icon: Icons.stop_outlined),
                      InfoRow('Created By', s.createdBy?.name, icon: Icons.edit_outlined),
                      InfoRow('Published At', s.publishedAt == null ? 'Belum dipublikasikan' : Fmt.dateTime(s.publishedAt), icon: Icons.public),
                      if (s.notes != null && s.notes!.isNotEmpty) InfoRow('Notes', s.notes, icon: Icons.notes),
                    ]),
                  ),
                  if (s.attendance != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [Expanded(child: Text('Absensi', style: AppText.label)), StatusBadge(s.attendance!.status, compact: true)]),
                        InfoRow('Check-in', Fmt.time(s.attendance!.checkInAt), icon: Icons.login),
                        InfoRow('Check-out', Fmt.time(s.attendance!.checkOutAt), icon: Icons.logout),
                      ]),
                    ),
                  ],
                  if (admin && s.history.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionHeader('History'),
                    AppCard(
                      child: Column(children: [
                        for (final h in s.history)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Icon(Icons.history, size: 18, color: AppColors.textMuted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${Fmt.humanize(asStr(h['action']))} oleh ${asStr(asMap(h['changed_by'])['name'], '-')}', style: AppText.bodyMedium),
                                  if (asStr(h['reason']).isNotEmpty) Text('Alasan: ${h['reason']}', style: AppText.caption),
                                  Text(Fmt.dateTime(asDate(h['created_at'])), style: AppText.muted),
                                ]),
                              ),
                            ]),
                          ),
                      ]),
                    ),
                  ],
                  if (editable || (admin && s.status == 'draft')) ...[
                    const SizedBox(height: 24),
                    if (s.status == 'draft')
                      PrimaryButton('Publish', icon: Icons.public, onPressed: () async {
                        final ok = await confirmDialog(context, title: 'Publikasikan jadwal?', message: '${s.employee.name} akan menerima notifikasi jadwal ini.', confirmLabel: 'Publish');
                        if (ok && context.mounted) _run(context, ref, () => repo.publish(id), 'Jadwal dipublikasikan');
                      }),
                    if (editable) ...[
                      const SizedBox(height: 10),
                      SecondaryButton('Edit', icon: Icons.edit_outlined, onPressed: () => context.push('/schedules/$id/edit').then((_) => ref.invalidate(scheduleDetailProvider(id)))),
                      const SizedBox(height: 10),
                      SecondaryButton('Cancel Schedule', icon: Icons.block, danger: true, onPressed: () async {
                        final r = await reasonDialog(context, title: 'Batalkan jadwal?', label: 'Alasan pembatalan (opsional)', requiredField: false, confirmLabel: 'Batalkan jadwal', danger: true);
                        if (r != null && context.mounted) _run(context, ref, () => repo.cancel(id, r), 'Jadwal dibatalkan');
                      }),
                    ],
                    if (s.status == 'draft') ...[
                      const SizedBox(height: 10),
                      SecondaryButton('Delete Draft', icon: Icons.delete_outline, danger: true, onPressed: () async {
                        final ok = await confirmDialog(context, title: 'Hapus draft?', message: 'Draft jadwal ini akan dihapus permanen.', confirmLabel: 'Hapus', danger: true);
                        if (!ok) return;
                        try {
                          await repo.delete(id);
                          ref.invalidate(schedulesRangeProvider);
                          if (context.mounted) {
                            showSnack(context, 'Draft jadwal dihapus');
                            context.pop();
                          }
                        } catch (e) {
                          if (context.mounted) showSnack(context, errorMessage(e), error: true);
                        }
                      }),
                    ],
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

class ScheduleFormPage extends ConsumerStatefulWidget {
  final int? id;
  const ScheduleFormPage({super.key, this.id});
  @override
  ConsumerState<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends ConsumerState<ScheduleFormPage> {
  final _form = GlobalKey<FormState>();
  final _notes = TextEditingController();
  int? _emp, _shift, _loc;
  DateTime? _date;
  TimeOfDay? _start, _end;
  bool _loading = false, _saving = false;
  String? _error;
  Map<String, String> _srv = {};

  bool get _edit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_edit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final s = await ref.read(scheduleRepoProvider).get(widget.id!);
      _emp = s.employee.id;
      _shift = s.shift?.id;
      _loc = s.location?.id;
      _date = s.workDate;
      _start = TimeOfDay.fromDateTime(s.startAt);
      _end = TimeOfDay.fromDateTime(s.endAt);
      _notes.text = s.notes ?? '';
    } catch (e) {
      _error = errorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _overnight => _start != null && _end != null && (_end!.hour * 60 + _end!.minute) <= (_start!.hour * 60 + _start!.minute);

  Future<void> _save(bool publish) async {
    setState(() => _srv = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final body = {
      'employee_id': _emp, 'shift_id': _shift, 'work_location_id': _loc, 'work_date': Fmt.iso(_date!),
      'start_time': Fmt.tod(_start!), 'end_time': Fmt.tod(_end!), 'notes': _notes.text.trim(),
    };
    try {
      final repo = ref.read(scheduleRepoProvider);
      final s = _edit ? await repo.update(widget.id!, body) : await repo.create(body);
      if (publish) await repo.publish(s.id);
      ref.invalidate(schedulesRangeProvider);
      ref.invalidate(dashboardProvider);
      if (_edit) ref.invalidate(scheduleDetailProvider(widget.id!));
      if (!mounted) return;
      showSnack(context, publish ? 'Jadwal disimpan dan dipublikasikan' : (_edit ? 'Jadwal diperbarui' : 'Jadwal disimpan sebagai draft'));
      context.pop();
    } on ApiException catch (e) {
      setState(() {
        _error = e.isValidation ? 'Periksa kembali isian yang ditandai.' : e.message; // 409 = konflik jadwal
        _srv = {for (final k in e.errors.keys) k: e.errors[k]!.first};
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emps = ref.watch(lookupProvider('/employees')).value;
    final shifts = ref.watch(lookupProvider('/shifts')).value;
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    return Scaffold(
      appBar: crewAppBar(_edit ? 'Edit Jadwal' : 'Buat Jadwal'),
      bottomNavigationBar: _loading
          ? null
          : StickyActionBar(children: _edit
              ? [PrimaryButton('Simpan perubahan', loading: _saving, onPressed: () => _save(false))]
              : [
                  PrimaryButton('Simpan & publikasikan', icon: Icons.public, loading: _saving, onPressed: () => _save(true)),
                  SecondaryButton('Simpan sebagai draft', onPressed: _saving ? null : () => _save(false)),
                ]),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(20), child: SkeletonList())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
                children: [
                  FormErrorBanner(_error),
                  FormSection(title: 'Karyawan & shift', children: [
                    SelectField<int>(
                      label: 'Karyawan', required: true, searchable: true, value: _emp,
                      options: toOpts(emps, sub: (e) => asStr(e['employee_code'])),
                      onChanged: (v) => setState(() {
                        _emp = v;
                        if (_loc == null) {
                          final e = emps?.where((x) => x['id'] == v).firstOrNull;
                          _loc = asMap(e?['work_location'])['id'] as int?;
                        }
                      }),
                      validator: (v) => _srv['employee_id'] ?? (v == null ? 'Karyawan wajib dipilih' : null),
                    ),
                    SelectField<int>(
                      label: 'Shift', required: true, value: _shift,
                      options: (shifts ?? []).map((s) => Opt<int>(asInt(s['id']), asStr(s['name']), '${asStr(s['start_time']).substring(0, 5)} – ${asStr(s['end_time']).substring(0, 5)}')).toList(),
                      onChanged: (v) => setState(() {
                        _shift = v;
                        final s = shifts?.where((x) => x['id'] == v).firstOrNull;
                        if (s != null) {
                          _start = Fmt.parseTod(asStr(s['start_time']));
                          _end = Fmt.parseTod(asStr(s['end_time']));
                        }
                      }),
                      validator: (v) => _srv['shift_id'] ?? (v == null ? 'Shift wajib dipilih' : null),
                    ),
                    SelectField<int>(label: 'Lokasi kerja', required: true, value: _loc, options: toOpts(locs), onChanged: (v) => setState(() => _loc = v),
                        validator: (v) => _srv['work_location_id'] ?? (v == null ? 'Lokasi kerja wajib dipilih' : null)),
                  ]),
                  FormSection(title: 'Waktu kerja', children: [
                    DateField(label: 'Tanggal kerja', required: true, value: _date, onChanged: (v) => setState(() => _date = v),
                        validator: (v) => _srv['work_date'] ?? (v == null ? 'Tanggal kerja wajib diisi' : null)),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: TimeField(label: 'Jam mulai', required: true, value: _start, onChanged: (v) => setState(() => _start = v), validator: (v) => v == null ? 'Wajib diisi' : null)),
                      const SizedBox(width: 12),
                      Expanded(child: TimeField(label: 'Jam selesai', required: true, value: _end, onChanged: (v) => setState(() => _end = v), validator: (v) => v == null ? 'Wajib diisi' : null)),
                    ]),
                    if (_overnight)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(AppRadius.input)),
                        child: Row(children: [
                          const Icon(Icons.nights_stay_outlined, color: AppColors.info, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text('Shift melewati tengah malam: berakhir keesokan harinya.', style: AppText.caption.copyWith(color: AppColors.info))),
                        ]),
                      ),
                  ]),
                  FormSection(title: 'Catatan', children: [
                    AppTextField(label: 'Catatan', controller: _notes, maxLines: 3, hint: 'Opsional'),
                  ]),
                ],
              ),
            ),
    );
  }
}
