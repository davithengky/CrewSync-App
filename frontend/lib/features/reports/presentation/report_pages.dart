import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../data/report_repository.dart';

const _types = {
  'attendance': ['Attendance Report', 'Kehadiran, keterlambatan, dan ketidakhadiran', Icons.fingerprint],
  'schedules': ['Schedule Report', 'Jadwal per periode, lokasi, dan status', Icons.calendar_month],
  'tasks': ['Task Report', 'Status penugasan dan ketepatan deadline', Icons.checklist],
  'leave': ['Leave Report', 'Pengajuan izin, sakit, dan cuti', Icons.beach_access],
  'performance': ['Performance Report', 'Hasil evaluasi kinerja karyawan', Icons.emoji_events],
};

const _palette = [AppColors.success, AppColors.danger, AppColors.warning, AppColors.info, AppColors.primary, AppColors.textMuted];

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: crewAppBar('Reports'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpace.pageH),
          children: [
            for (final e in _types.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () => context.push('/reports/${e.key}'),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                      child: Icon(e.value[2] as IconData, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.value[0] as String, style: AppText.bodySemi),
                      Text(e.value[1] as String, style: AppText.caption),
                    ])),
                    const Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ]),
                ),
              ),
          ],
        ),
      );
}

class ReportDetailPage extends ConsumerStatefulWidget {
  final String type;
  const ReportDetailPage({super.key, required this.type});
  @override
  ConsumerState<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends ConsumerState<ReportDetailPage> {
  Q _f = const Q();
  int _page = 1;
  DateTimeRange? _range;

  Q get _q => Q({..._f.m, 'type': widget.type, 'page': '$_page', 'per_page': '10'});

  List<Opt<String>> get _statusOpts {
    switch (widget.type) {
      case 'attendance': return const [Opt('present', 'Present'), Opt('late', 'Late'), Opt('absent', 'Absent'), Opt('incomplete', 'Incomplete')];
      case 'schedules': return const [Opt('draft', 'Draft'), Opt('published', 'Published'), Opt('cancelled', 'Cancelled'), Opt('completed', 'Completed')];
      case 'tasks': return const [Opt('todo', 'To Do'), Opt('in_progress', 'In Progress'), Opt('submitted', 'Submitted'), Opt('approved', 'Approved')];
      case 'leave': return const [Opt('pending', 'Pending'), Opt('approved', 'Approved'), Opt('rejected', 'Rejected')];
      default: return const [];
    }
  }

  void _setF(Q f) => setState(() {
        _f = f;
        _page = 1;
      });

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).user?.role ?? 'owner';
    final async = ref.watch(reportProvider(_q));
    final deps = ref.watch(lookupProvider('/departments')).value;
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    String? label(List<Map<String, dynamic>>? l, String? id) {
      if (id == null || l == null) return null;
      final m = l.where((e) => '${e['id']}' == id);
      return m.isEmpty ? null : '${m.first['name']}';
    }

    return Scaffold(
      appBar: crewAppBar(_types[widget.type]![0] as String),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(reportProvider(_q).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 40),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                FilterChipButton('Rentang tanggal', _range == null ? null : Fmt.range(_range!.start, _range!.end), () async {
                  final r = await showDateRangePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 365)), initialDateRange: _range);
                  if (r != null) {
                    _range = r;
                    _setF(_f.set('from', Fmt.iso(r.start)).set('to', Fmt.iso(r.end)));
                  }
                }, onClear: () {
                  _range = null;
                  _setF(_f.set('from', null).set('to', null));
                }),
                if (role != 'supervisor' && widget.type != 'performance') ...[
                  FilterChipButton('Department', label(deps, _f['department_id']), () async {
                    final r = await showSelectSheet<int>(context, title: 'Department', options: toOpts(deps), selected: int.tryParse(_f['department_id'] ?? ''), allowClear: true);
                    if (r != null) _setF(_f.set('department_id', r.value?.toString()));
                  }, onClear: () => _setF(_f.set('department_id', null))),
                ],
                if (role != 'supervisor' && (widget.type == 'attendance' || widget.type == 'schedules'))
                  FilterChipButton('Location', label(locs, _f['location_id']), () async {
                    final r = await showSelectSheet<int>(context, title: 'Location', options: toOpts(locs), selected: int.tryParse(_f['location_id'] ?? ''), allowClear: true);
                    if (r != null) _setF(_f.set('location_id', r.value?.toString()));
                  }, onClear: () => _setF(_f.set('location_id', null))),
                if (_statusOpts.isNotEmpty)
                  FilterChipButton('Status', _f['status'] == null ? null : Fmt.humanize(_f['status']!), () async {
                    final r = await showSelectSheet<String>(context, title: 'Status', options: _statusOpts, selected: _f['status'], allowClear: true);
                    if (r != null) _setF(_f.set('status', r.value));
                  }, onClear: () => _setF(_f.set('status', null))),
              ]),
            ),
            const SizedBox(height: 16),
            AsyncView<ReportData>(
              value: async,
              onRetry: () => ref.invalidate(reportProvider(_q)),
              builder: (d) {
                final items = d.chartItems;
                final maxV = items.fold<double>(1, (m, e) => asDouble(e['value']) > m ? asDouble(e['value']) : m);
                final segs = [for (var i = 0; i < items.length; i++) Seg(asStr(items[i]['label']), asDouble(items[i]['value']), _palette[i % _palette.length])];
                final sum = segs.fold<double>(0, (a, b) => a + b.value);
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TwoCol([for (final s in d.summary) SummaryCard(label: asStr(s['label']), value: asStr(s['value']), icon: Icons.analytics_outlined)]),
                  if (items.isNotEmpty && sum > 0) ...[
                    const SizedBox(height: 4),
                    AppCard(
                      child: d.chartType == 'donut'
                          ? Row(children: [
                              DonutChart(segments: segs, centerValue: '${sum.round()}', centerLabel: 'total'),
                              const SizedBox(width: 20),
                              Expanded(child: Legend(segs)),
                            ])
                          : Column(children: [for (var i = 0; i < segs.length; i++) BarRow(label: segs[i].label, value: segs[i].value, max: maxV, color: _palette[i % _palette.length])]),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: Text('Detail (${d.total} data)', style: AppText.h3.copyWith(fontSize: 16))),
                  ]),
                  const SizedBox(height: 10),
                  if (d.rows.isEmpty)
                    const EmptyState(icon: Icons.table_chart_outlined, title: 'Tidak ada data', message: 'Ubah rentang tanggal atau filter untuk melihat data lain.')
                  else
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 22,
                          horizontalMargin: 14,
                          headingTextStyle: AppText.captionMedium.copyWith(color: AppColors.navy, fontWeight: FontWeight.w700),
                          dataTextStyle: AppText.body,
                          columns: [for (final c in d.columns) DataColumn(label: Text(c))],
                          rows: [for (final r in d.rows) DataRow(cells: [for (final c in r) DataCell(Text(c))])],
                        ),
                      ),
                    ),
                  if (d.lastPage > 1) ...[
                    const SizedBox(height: 14),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      SecondaryButton('Sebelumnya', icon: Icons.chevron_left, expand: false, onPressed: d.page > 1 ? () => setState(() => _page--) : null),
                      Text('Halaman ${d.page} / ${d.lastPage}', style: AppText.bodyMedium),
                      SecondaryButton('Berikutnya', icon: Icons.chevron_right, expand: false, onPressed: d.page < d.lastPage ? () => setState(() => _page++) : null),
                    ]),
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
