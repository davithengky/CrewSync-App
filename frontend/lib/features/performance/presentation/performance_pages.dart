import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../../dashboard/data/dashboard_provider.dart';
import '../data/performance_repository.dart';

Color _scoreColor(double s) => s >= 85 ? AppColors.success : (s >= 70 ? AppColors.info : (s >= 55 ? AppColors.warning : AppColors.danger));

class PerformancePage extends ConsumerWidget {
  const PerformancePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider).user!;
    final st = ref.watch(reviewsProvider);
    final n = ref.read(reviewsProvider.notifier);
    final canReview = u.role != 'employee';
    return Scaffold(
      appBar: crewAppBar(u.role == 'employee' ? 'My Performance' : 'Performance'),
      floatingActionButton: canReview
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/performance/review').then((_) => ref.invalidate(reviewsProvider)),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.rate_review),
              label: Text('New Review', style: AppText.button),
            )
          : null,
      body: PagedListView<Review>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        empty: const EmptyState(icon: Icons.emoji_events_outlined, title: 'Belum ada evaluasi', message: 'Hasil evaluasi kinerja akan tampil di sini setelah supervisor menyimpan review.'),
        itemBuilder: (c, r) {
          final color = _scoreColor(r.total);
          return AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 4)),
                  child: Text(r.total.toStringAsFixed(0), style: AppText.h2.copyWith(color: color)),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.role == 'employee' ? 'Periode ${Fmt.date(r.periodStart)} – ${Fmt.date(r.periodEnd)}' : r.employee.name, style: AppText.bodySemi),
                  if (u.role != 'employee') Text('${Fmt.date(r.periodStart)} – ${Fmt.date(r.periodEnd)}', style: AppText.caption),
                  Text('Dinilai oleh ${r.reviewer}', style: AppText.caption),
                ])),
              ]),
              const SizedBox(height: 12),
              for (final it in r.items)
                BarRow(
                  label: '${it['name']} (bobot ${asDouble(it['weight']).toStringAsFixed(0)}%)',
                  value: asDouble(it['score']),
                  max: 100,
                  trailing: asDouble(it['score']).toStringAsFixed(0),
                  color: _scoreColor(asDouble(it['score'])),
                ),
              if ((r.comments ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(10)),
                  child: Text(r.comments!, style: AppText.body),
                ),
              ],
            ]),
          );
        },
      ),
    );
  }
}

class ReviewFormPage extends ConsumerStatefulWidget {
  const ReviewFormPage({super.key});
  @override
  ConsumerState<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends ConsumerState<ReviewFormPage> {
  final _form = GlobalKey<FormState>();
  final _comments = TextEditingController();
  final _scores = <int, TextEditingController>{};
  int? _emp;
  DateTime? _from, _to;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comments.dispose();
    for (final c in _scores.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<Criteria> criteria) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(performanceRepoProvider).create({
        'employee_id': _emp, 'period_start': Fmt.iso(_from!), 'period_end': Fmt.iso(_to!), 'comments': _comments.text.trim(),
        'items': [for (final c in criteria) {'criteria_id': c.id, 'score': double.parse(_scores[c.id]!.text.replaceAll(',', '.'))}],
      });
      ref.invalidate(reviewsProvider);
      ref.invalidate(dashboardProvider);
      if (!mounted) return;
      showSnack(context, 'Review kinerja disimpan');
      context.pop();
    } on ApiException catch (e) {
      setState(() => _error = e.errors.isNotEmpty ? e.errors.values.first.first : e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emps = ref.watch(lookupProvider('/employees')).value;
    final crit = ref.watch(criteriaProvider);
    final me = ref.watch(authProvider).user!;
    return Scaffold(
      appBar: crewAppBar('Review Kinerja'),
      bottomNavigationBar: StickyActionBar(children: [
        PrimaryButton('Simpan review', icon: Icons.save_outlined, loading: _saving, onPressed: crit.hasValue ? () => _save(crit.value!) : null),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
          children: [
            FormErrorBanner(_error),
            FormSection(title: 'Karyawan & periode', children: [
              SelectField<int>(
                label: 'Karyawan', required: true, searchable: true, value: _emp,
                options: toOpts((emps ?? []).where((e) => e['id'] != me.id).toList(), sub: (e) => asStr(e['employee_code'])),
                onChanged: (v) => setState(() => _emp = v),
                validator: (v) => v == null ? 'Karyawan wajib dipilih' : null,
              ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: DateField(label: 'Awal periode', required: true, value: _from, onChanged: (v) => setState(() => _from = v), validator: (v) => v == null ? 'Wajib diisi' : null)),
                const SizedBox(width: 12),
                Expanded(
                    child: DateField(
                        label: 'Akhir periode', required: true, value: _to, onChanged: (v) => setState(() => _to = v),
                        validator: (v) => v == null ? 'Wajib diisi' : (_from != null && v.isBefore(_from!) ? 'Sebelum awal' : null))),
              ]),
            ]),
            AsyncView<List<Criteria>>(
              value: crit,
              onRetry: () => ref.invalidate(criteriaProvider),
              builder: (list) => Column(children: [
                FormSection(
                  title: 'Penilaian',
                  subtitle: 'Nilai 0–100 per kriteria. Skor total dihitung server sesuai bobot.',
                  children: [
                    for (final c in list)
                      AppTextField(
                        label: '${c.name} (bobot ${c.weight.toStringAsFixed(0)}%)',
                        required: true,
                        controller: _scores.putIfAbsent(c.id, () => TextEditingController()),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        hint: '0 – 100',
                        validator: (v) {
                          final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                          if (n == null) return 'Nilai wajib diisi';
                          if (n < 0 || n > 100) return 'Nilai harus 0–100';
                          return null;
                        },
                      ),
                  ],
                ),
                FormSection(title: 'Komentar', children: [
                  AppTextField(label: 'Catatan evaluasi', controller: _comments, maxLines: 4, hint: 'Opsional'),
                ]),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
