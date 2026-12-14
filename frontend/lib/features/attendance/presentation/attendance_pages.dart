import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../data/attendance_repository.dart';
import 'attendance_flow.dart';

/// Kartu absensi utama (Home & halaman Attendance): durasi kerja besar, progress shift, tombol aksi.
class AttendanceHeroCard extends ConsumerWidget {
  final Schedule? schedule;
  const AttendanceHeroCard({super.key, required this.schedule});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final s = schedule;
    final info = attInfo(s, now);
    final a = s?.attendance;
    final inAt = a?.checkInAt, outAt = a?.checkOutAt;
    final canIn = info.phase == AttPhase.canCheckIn;
    final canOut = info.phase == AttPhase.canCheckOut;

    final worked = inAt == null ? Duration.zero : (outAt ?? now).difference(inAt);
    var progress = 0.0;
    if (s != null && inAt != null) {
      final total = s.endAt.difference(s.startAt).inSeconds;
      if (total > 0) progress = (worked.inSeconds / total).clamp(0.0, 1.0).toDouble();
    }
    final big = inAt != null ? Fmt.hm(worked) : Fmt.time(now);
    final bigSub = inAt != null ? 'jam bekerja' : 'waktu sekarang';

    String pill;
    Color pillFg, pillBg;
    if (a != null) {
      switch (a.status) {
        case 'late':
          pill = 'Terlambat'; pillFg = AppColors.danger; pillBg = AppColors.dangerLight;
          break;
        case 'incomplete':
          pill = 'Belum lengkap'; pillFg = AppColors.warning; pillBg = AppColors.warningLight;
          break;
        default:
          pill = 'Tepat waktu'; pillFg = AppColors.success; pillBg = AppColors.successLight;
      }
    } else if (s == null) {
      pill = 'Tidak ada jadwal'; pillFg = AppColors.textSecondary; pillBg = AppColors.neutralLight;
    } else if (info.phase == AttPhase.ended) {
      pill = 'Tidak hadir'; pillFg = AppColors.danger; pillBg = AppColors.dangerLight;
    } else {
      pill = 'Belum check-in'; pillFg = AppColors.textSecondary; pillBg = AppColors.neutralLight;
    }

    final label = canOut ? 'Check-out' : (info.phase == AttPhase.done ? 'Absensi selesai' : 'Check-in');
    return AppCard(
      padding: const EdgeInsets.all(20),
      borderColor: AppColors.border,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Shift hari ini', style: AppText.secondary)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(99)),
            child: Text(pill, style: AppText.captionMedium.copyWith(color: pillFg, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(big, style: AppText.display.copyWith(fontSize: 44, letterSpacing: -1.5, height: 1.05)),
          const SizedBox(width: 8),
          Text(bigSub, style: AppText.secondary),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: AppColors.neutralLight, valueColor: const AlwaysStoppedAnimation(AppColors.primary)),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(inAt != null ? 'Masuk ${Fmt.time(inAt)}' : (s != null ? 'Mulai ${Fmt.time(s.startAt)}' : '--:--'), style: AppText.caption),
          Text(outAt != null ? 'Keluar ${Fmt.time(outAt)}' : (s != null ? 'Selesai ${Fmt.time(s.endAt)}' : '--:--'), style: AppText.caption),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: (canIn || canOut) && s != null ? () => runAttendanceFlow(context, ref, s, checkIn: canIn) : null,
                icon: Icon(canOut ? Icons.logout_rounded : (info.phase == AttPhase.done ? Icons.check_circle_outline : Icons.login_rounded), size: 20),
                label: Text(label, style: AppText.button),
                style: FilledButton.styleFrom(
                  backgroundColor: canIn ? AppColors.primary : AppColors.navy,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.neutralLight,
                  disabledForegroundColor: AppColors.textMuted,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: 'Info lokasi kerja',
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button), side: const BorderSide(color: AppColors.border)),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.button),
                onTap: s?.location == null
                    ? null
                    : () => showResultSheet(context,
                        success: true,
                        icon: Icons.place_outlined,
                        title: s!.location!.name,
                        message: '${s.location!.address}\nAbsensi hanya valid dalam radius ${s.location!.radius} m dari titik lokasi.'),
                child: const SizedBox(width: 54, height: 54, child: Icon(Icons.place_outlined, color: AppColors.navy)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.info_outline, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              s == null ? info.message : '${s.shift?.name ?? 'Shift'} • ${s.location?.name ?? '-'}\n${info.message}',
              style: AppText.caption,
            ),
          ),
        ]),
      ]),
    );
  }
}

class AttendancePage extends ConsumerWidget {
  const AttendancePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role ?? 'employee';
    if (role == 'employee') return const _EmployeeAttendance();
    return const _MonitoringPage();
  }
}

class _EmployeeAttendance extends ConsumerWidget {
  const _EmployeeAttendance();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: crewAppBar('Attendance',
            actions: [
              IconButton(
                tooltip: 'Koreksi absensi',
                icon: const Icon(Icons.fact_check_outlined),
                onPressed: () => context.push('/attendance/corrections'),
              ),
            ],
            bottom: crewTabBar(const ['Hari ini', 'Riwayat'])),
        body: const TabBarView(children: [_TodayTab(), _HistoryTab()]),
      ),
    );
  }
}

class _TodayTab extends ConsumerWidget {
  const _TodayTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(todaySchedulesProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    return RefreshIndicator(
      onRefresh: () => ref.refresh(todaySchedulesProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 32),
        children: [
          AsyncView<List<Schedule>>(
            value: async,
            onRetry: () => ref.invalidate(todaySchedulesProvider),
            builder: (list) {
              final s = pickSchedule(list, now);
              return Column(children: [
                AttendanceHeroCard(schedule: s),
                if (s != null && s.location != null) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Lokasi kerja', style: AppText.label),
                      const SizedBox(height: 8),
                      InfoRow('Nama', s.location!.name, icon: Icons.place_outlined),
                      InfoRow('Alamat', s.location!.address, icon: Icons.map_outlined),
                      InfoRow('Radius', '${s.location!.radius} m dari titik lokasi', icon: Icons.radar),
                    ]),
                  ),
                ],
                if (list.length > 1) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Jadwal lain hari ini', style: AppText.label),
                      for (final x in list.where((e) => e.id != s?.id))
                        InfoRow(x.shift?.name ?? 'Shift', x.timeRange, trailing: Row(children: [Expanded(child: Text(x.timeRange, style: AppText.bodyMedium)), StatusBadge(x.status, compact: true)])),
                    ]),
                  ),
                ],
                if (AppConfig.useMockApi) ...[const SizedBox(height: 16), const _SimCard()],
              ]);
            },
          ),
        ],
      ),
    );
  }
}

class _SimCard extends ConsumerWidget {
  const _SimCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cur = ref.watch(locSimProvider);
    const labels = {
      LocSim.inside: 'Di lokasi kerja',
      LocSim.outside: 'Di luar area',
      LocSim.lowAccuracy: 'Akurasi rendah',
      LocSim.device: 'GPS perangkat',
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.science_outlined, size: 18, color: AppColors.info),
          const SizedBox(width: 8),
          Text('Demo: simulasi posisi GPS', style: AppText.bodySemi.copyWith(color: AppColors.info)),
        ]),
        const SizedBox(height: 4),
        Text('Uji skenario geofence tanpa berpindah tempat. Hanya muncul di mode demo.', style: AppText.caption),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in labels.entries)
            ChoiceChip(
              label: Text(e.value),
              selected: cur == e.key,
              onSelected: (_) => ref.read(locSimProvider.notifier).state = e.key,
              selectedColor: AppColors.navy,
              labelStyle: AppText.captionMedium.copyWith(color: cur == e.key ? Colors.white : AppColors.navy),
              backgroundColor: Colors.white,
              showCheckmark: false,
            ),
        ]),
      ]),
    );
  }
}

class _HistoryTab extends ConsumerStatefulWidget {
  const _HistoryTab();
  @override
  ConsumerState<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<_HistoryTab> {
  Q _q = const Q();
  DateTimeRange? _range;

  static const _statuses = [
    Opt('present', 'Present'), Opt('late', 'Late'), Opt('absent', 'Absent'), Opt('incomplete', 'Incomplete'),
  ];

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(historyProvider(_q));
    final n = ref.read(historyProvider(_q).notifier);
    return PagedListView<Attendance>(
      state: st,
      onRefresh: n.refresh,
      onLoadMore: n.loadMore,
      header: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            FilterChipButton('Rentang tanggal', _range == null ? null : Fmt.range(_range!.start, _range!.end), () async {
              final r = await showDateRangePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 1)), initialDateRange: _range);
              if (r != null) {
                setState(() {
                  _range = r;
                  _q = _q.set('from', Fmt.iso(r.start)).set('to', Fmt.iso(r.end));
                });
              }
            }, onClear: () => setState(() {
                  _range = null;
                  _q = _q.set('from', null).set('to', null);
                })),
            FilterChipButton('Status', _q['status'] == null ? null : Fmt.humanize(_q['status']!), () async {
              final r = await showSelectSheet<String>(context, title: 'Status', options: _statuses, selected: _q['status'], allowClear: true);
              if (r != null) setState(() => _q = _q.set('status', r.value));
            }, onClear: () => setState(() => _q = _q.set('status', null))),
          ]),
        ),
      ),
      empty: const EmptyState(icon: Icons.fingerprint, title: 'Belum ada riwayat absensi', message: 'Riwayat check-in dan check-out Anda akan tampil di sini.'),
      itemBuilder: (c, a) => _AttCard(a, showEmployee: false,
          onTap: a.id == null ? null : () => context.push('/attendance/${a.id}')),
    );
  }
}

class _AttCard extends StatelessWidget {
  final Attendance a;
  final bool showEmployee;
  final VoidCallback? onTap;
  const _AttCard(this.a, {required this.showEmployee, this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = a.schedule;
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (showEmployee && a.employee != null) ...[AppAvatar(a.employee!.name, size: 38), const SizedBox(width: 10)],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(showEmployee ? (a.employee?.name ?? '-') : (s == null ? '-' : Fmt.dateLong(s.workDate)), style: AppText.bodySemi),
            Text(
                showEmployee
                    ? '${a.department?.name ?? '-'} • ${s?.location?.name ?? '-'}'
                    : '${s?.shift?.name ?? '-'} • ${s?.location?.name ?? '-'}',
                style: AppText.caption, overflow: TextOverflow.ellipsis),
          ])),
          StatusBadge(a.status, compact: true),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _cell(Icons.schedule, 'Jadwal', s?.timeRange ?? '-'),
          _cell(Icons.login, 'Check-in', Fmt.time(a.checkInAt)),
          _cell(Icons.logout, 'Check-out', Fmt.time(a.checkOutAt)),
        ]),
      ]),
    );
  }

  Widget _cell(IconData i, String l, String v) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: AppText.muted),
          const SizedBox(height: 2),
          Text(v, style: AppText.bodyMedium, overflow: TextOverflow.ellipsis),
        ]),
      );
}

class _MonitoringPage extends ConsumerStatefulWidget {
  const _MonitoringPage();
  @override
  ConsumerState<_MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends ConsumerState<_MonitoringPage> {
  DateTime _date = DateTime.now();
  Q _f = const Q();

  Q get _q => _f.set('date', Fmt.iso(_date));

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).user?.role ?? 'owner';
    final st = ref.watch(monitorProvider(_q));
    final n = ref.read(monitorProvider(_q).notifier);
    final deps = ref.watch(lookupProvider('/departments')).value;
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    return Scaffold(
      appBar: crewAppBar(role == 'supervisor' ? 'Team Attendance' : 'Attendance',
          actions: [
            IconButton(
              tooltip: 'Koreksi absensi',
              icon: const Icon(Icons.fact_check_outlined),
              onPressed: () => context.push('/attendance/corrections'),
            ),
          ]),
      body: PagedListView<Attendance>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconButton(tooltip: 'Hari sebelumnya', onPressed: () => setState(() => _date = _date.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  final r = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 60)));
                  if (r != null) setState(() => _date = r);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(children: [
                    Text(Fmt.dateLong(_date), style: AppText.bodySemi, textAlign: TextAlign.center),
                    Text('${st.total} jadwal', style: AppText.caption),
                  ]),
                ),
              ),
            ),
            IconButton(tooltip: 'Hari berikutnya', onPressed: () => setState(() => _date = _date.add(const Duration(days: 1))), icon: const Icon(Icons.chevron_right)),
          ]),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              if (role != 'supervisor') ...[
                FilterChipButton('Department', _label(deps, _f['department_id']), () async {
                  final r = await showSelectSheet<int>(context, title: 'Department', options: toOpts(deps), selected: int.tryParse(_f['department_id'] ?? ''), allowClear: true);
                  if (r != null) setState(() => _f = _f.set('department_id', r.value?.toString()));
                }, onClear: () => setState(() => _f = _f.set('department_id', null))),
                FilterChipButton('Location', _label(locs, _f['location_id']), () async {
                  final r = await showSelectSheet<int>(context, title: 'Location', options: toOpts(locs), selected: int.tryParse(_f['location_id'] ?? ''), allowClear: true);
                  if (r != null) setState(() => _f = _f.set('location_id', r.value?.toString()));
                }, onClear: () => setState(() => _f = _f.set('location_id', null))),
              ],
              FilterChipButton('Status', _f['status'] == null ? null : Fmt.humanize(_f['status']!), () async {
                final r = await showSelectSheet<String>(context, title: 'Status', allowClear: true, selected: _f['status'], options: const [
                  Opt('present', 'Present'), Opt('late', 'Late'), Opt('absent', 'Absent'), Opt('incomplete', 'Incomplete'), Opt('not_started', 'Not Started'),
                ]);
                if (r != null) setState(() => _f = _f.set('status', r.value));
              }, onClear: () => setState(() => _f = _f.set('status', null))),
            ]),
          ),
          const SizedBox(height: 12),
          _SummaryStrip(asMap(st.meta['summary'])),
          const SizedBox(height: 12),
        ]),
        empty: const EmptyState(icon: Icons.fingerprint, title: 'Tidak ada data absensi', message: 'Tidak ada jadwal terpublikasi pada tanggal dan filter ini.'),
        itemBuilder: (c, a) => _AttCard(a, showEmployee: true,
            onTap: a.id == null ? null : () => context.push('/attendance/${a.id}')),
      ),
    );
  }

  String? _label(List<Map<String, dynamic>>? l, String? id) {
    if (id == null || l == null) return null;
    final m = l.where((e) => '${e['id']}' == id);
    return m.isEmpty ? null : '${m.first['name']}';
  }
}


class _SummaryStrip extends StatelessWidget {
  final Map<String, dynamic> m;
  const _SummaryStrip(this.m);
  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String key, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Column(children: [
              Text('${asInt(m[key])}', style: AppText.h2.copyWith(color: c)),
              const SizedBox(height: 2),
              Text(label, style: AppText.caption),
            ]),
          ),
        );
    return Row(children: [
      cell('Hadir', 'present', AppColors.success), const SizedBox(width: 8),
      cell('Terlambat', 'late', AppColors.danger), const SizedBox(width: 8),
      cell('Absen', 'absent', AppColors.textSecondary), const SizedBox(width: 8),
      cell('Belum lengkap', 'incomplete', AppColors.warning),
    ]);
  }
}
