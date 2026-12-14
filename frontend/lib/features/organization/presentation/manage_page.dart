import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/providers/paged.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';

enum FT { text, multiline, integer, decimal, time }

class FieldSpec {
  final String key, label;
  final FT type;
  final bool required;
  final String? hint;
  final String? Function(String?)? validator;
  const FieldSpec(this.key, this.label, this.type, {this.required = true, this.hint, this.validator});
}

class CrudConfig {
  final String title, singular, endpoint;
  final IconData icon;
  final List<FieldSpec> fields;
  final List<String> Function(Map<String, dynamic>) lines;
  const CrudConfig(this.title, this.singular, this.endpoint, this.icon, this.fields, this.lines);
}

String _t5(dynamic v) => asStr(v).length >= 5 ? asStr(v).substring(0, 5) : asStr(v);

final _configs = <String, CrudConfig>{
  'departments': CrudConfig('Departments', 'Department', '/departments', Icons.apartment_outlined, const [
    FieldSpec('name', 'Department Name', FT.text, hint: 'mis. Store Operations'),
    FieldSpec('description', 'Description', FT.multiline, required: false, hint: 'Deskripsi singkat'),
  ], (m) => [asStr(m['description']), '${asInt(m['employees_count'])} karyawan']),
  'positions': CrudConfig('Positions', 'Position', '/positions', Icons.work_outline, const [
    FieldSpec('name', 'Position Name', FT.text, hint: 'mis. Cashier'),
    FieldSpec('description', 'Description', FT.multiline, required: false, hint: 'Deskripsi singkat'),
  ], (m) => [asStr(m['description']), '${asInt(m['employees_count'])} karyawan']),
  'work-locations': CrudConfig('Work Locations', 'Work Location', '/work-locations', Icons.place_outlined, [
    const FieldSpec('name', 'Location Name', FT.text, hint: 'mis. Outlet Tunjungan Plaza'),
    const FieldSpec('address', 'Address', FT.multiline, hint: 'Alamat lengkap'),
    FieldSpec('latitude', 'Latitude', FT.decimal, hint: '-7.2575', validator: V.number(-90, 90, 'Latitude')),
    FieldSpec('longitude', 'Longitude', FT.decimal, hint: '112.7521', validator: V.number(-180, 180, 'Longitude')),
    FieldSpec('attendance_radius_m', 'Attendance Radius (meter)', FT.integer, hint: '100', validator: V.intMin(1, 'Radius')),
  ], (m) => [asStr(m['address']), 'Radius absensi ${asInt(m['attendance_radius_m'])} m • ${asDouble(m['latitude']).toStringAsFixed(4)}, ${asDouble(m['longitude']).toStringAsFixed(4)}']),
  'shifts': CrudConfig('Shifts', 'Shift', '/shifts', Icons.schedule_outlined, [
    const FieldSpec('name', 'Shift Name', FT.text, hint: 'mis. Morning'),
    const FieldSpec('start_time', 'Start Time', FT.time),
    const FieldSpec('end_time', 'End Time', FT.time),
    FieldSpec('break_duration_minutes', 'Break Duration (menit)', FT.integer, hint: '60', validator: V.intMin(0, 'Durasi istirahat')),
    FieldSpec('grace_period_minutes', 'Grace Period (menit)', FT.integer, hint: '15', validator: V.intMin(0, 'Grace period')),
  ], (m) {
    final over = _t5(m['end_time']).compareTo(_t5(m['start_time'])) <= 0;
    return ['${_t5(m['start_time'])} – ${_t5(m['end_time'])}${over ? ' (lewat tengah malam)' : ''}',
      'Istirahat ${asInt(m['break_duration_minutes'])} mnt • Grace ${asInt(m['grace_period_minutes'])} mnt'];
  }),
};

final crudProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<Map<String, dynamic>>, PagedState<Map<String, dynamic>>, Q>((ref, q) {
  final api = ref.watch(apiProvider);
  final kind = q['kind']!;
  return PagedNotifier((p) async {
    final r = await api.get('/$kind', query: {'search': q['search'], 'page': p, 'per_page': 15});
    return Paged.from(r.data, r.meta, (m) => m);
  });
});

class ManagePage extends ConsumerStatefulWidget {
  final String kind;
  const ManagePage({super.key, required this.kind});
  @override
  ConsumerState<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends ConsumerState<ManagePage> {
  String _search = '';
  CrudConfig get cfg => _configs[widget.kind]!;
  Q get _q => Q({'kind': widget.kind, if (_search.isNotEmpty) 'search': _search});

  Future<void> _open([Map<String, dynamic>? item]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CrudSheet(cfg, item),
    );
    if (saved == true) {
      ref.invalidate(crudProvider);
      ref.invalidate(lookupProvider(cfg.endpoint));
    }
  }

  Future<void> _toggle(Map<String, dynamic> m) async {
    final active = asBool(m['is_active'], true);
    if (active) {
      final ok = await confirmDialog(context,
          title: 'Nonaktifkan ${cfg.singular}?', message: '"${m['name']}" tidak dapat dipakai untuk data baru. Data lama tetap tersimpan.', confirmLabel: 'Nonaktifkan', danger: true);
      if (!ok) return;
    }
    try {
      await ref.read(apiProvider).put('${cfg.endpoint}/${m['id']}', body: {...m, 'is_active': !active});
      ref.invalidate(crudProvider);
      ref.invalidate(lookupProvider(cfg.endpoint));
      if (mounted) showSnack(context, active ? '${cfg.singular} dinonaktifkan' : '${cfg.singular} diaktifkan');
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    }
  }

  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await confirmDialog(context,
        title: 'Hapus ${cfg.singular}?',
        message: '"${m['name']}" akan dihapus permanen. Data yang sudah dipakai transaksi tidak dapat dihapus; nonaktifkan saja.',
        confirmLabel: 'Hapus permanen',
        danger: true);
    if (!ok) return;
    try {
      await ref.read(apiProvider).delete('${cfg.endpoint}/${m['id']}');
      ref.invalidate(crudProvider);
      ref.invalidate(lookupProvider(cfg.endpoint));
      if (mounted) showSnack(context, '${cfg.singular} dihapus');
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(crudProvider(_q));
    final n = ref.read(crudProvider(_q).notifier);
    return Scaffold(
      appBar: crewAppBar(cfg.title),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text('Add ${cfg.singular}', style: AppText.button),
      ),
      body: PagedListView<Map<String, dynamic>>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        header: Padding(padding: const EdgeInsets.only(bottom: 12), child: SearchBarField(hint: 'Cari ${cfg.title.toLowerCase()}', onChanged: (v) => setState(() => _search = v))),
        empty: EmptyState(icon: cfg.icon, title: 'Belum ada ${cfg.title.toLowerCase()}', message: 'Tambahkan data pertama Anda.', actionLabel: 'Add ${cfg.singular}', onAction: () => _open()),
        itemBuilder: (c, m) {
          final active = asBool(m['is_active'], true);
          final lines = cfg.lines(m).where((e) => e.isNotEmpty).toList();
          return AppCard(
            onTap: () => _open(m),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Icon(cfg.icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${m['name']}', style: AppText.bodySemi),
                  for (final l in lines) Text(l, style: AppText.caption),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                StatusBadge(active ? 'active' : 'inactive', compact: true),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz, color: AppColors.textMuted),
                  tooltip: 'Aksi',
                  onSelected: (v) => switch (v) {
                    'edit' => _open(m),
                    'toggle' => _toggle(m),
                    _ => _delete(m),
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'toggle', child: Text(active ? 'Deactivate' : 'Activate')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
            ]),
          );
        },
      ),
    );
  }
}

class _CrudSheet extends ConsumerStatefulWidget {
  final CrudConfig cfg;
  final Map<String, dynamic>? item;
  const _CrudSheet(this.cfg, this.item);
  @override
  ConsumerState<_CrudSheet> createState() => _CrudSheetState();
}

class _CrudSheetState extends ConsumerState<_CrudSheet> {
  final _form = GlobalKey<FormState>();
  final _ctrl = <String, TextEditingController>{};
  final _times = <String, TimeOfDay?>{};
  bool _saving = false;
  String? _error;
  Map<String, String> _srv = {};

  @override
  void initState() {
    super.initState();
    for (final f in widget.cfg.fields) {
      final v = widget.item?[f.key];
      if (f.type == FT.time) {
        _times[f.key] = Fmt.parseTod(v?.toString());
      } else {
        _ctrl[f.key] = TextEditingController(text: v == null ? '' : '$v');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _srv = {});
    if (!_form.currentState!.validate()) return;
    final body = <String, dynamic>{};
    for (final f in widget.cfg.fields) {
      if (f.type == FT.time) {
        body[f.key] = Fmt.tod(_times[f.key]!);
      } else if (f.type == FT.integer) {
        body[f.key] = int.parse(_ctrl[f.key]!.text.trim());
      } else if (f.type == FT.decimal) {
        body[f.key] = double.parse(_ctrl[f.key]!.text.trim().replaceAll(',', '.'));
      } else {
        body[f.key] = _ctrl[f.key]!.text.trim();
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final api = ref.read(apiProvider);
      if (widget.item == null) {
        await api.post(widget.cfg.endpoint, body: body);
      } else {
        await api.put('${widget.cfg.endpoint}/${widget.item!['id']}', body: body);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
      showSnack(context, widget.item == null ? '${widget.cfg.singular} ditambahkan' : '${widget.cfg.singular} diperbarui');
    } on ApiException catch (e) {
      setState(() {
        _error = e.isValidation ? 'Periksa kembali isian yang ditandai.' : e.message;
        _srv = {for (final k in e.errors.keys) k: e.errors[k]!.first};
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.cfg;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Form(
          key: _form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl),
            children: [
              Text(widget.item == null ? 'Add ${cfg.singular}' : 'Edit ${cfg.singular}', style: AppText.h2),
              const SizedBox(height: 16),
              FormErrorBanner(_error),
              for (final f in cfg.fields)
                if (f.type == FT.time)
                  TimeField(
                    label: f.label,
                    required: true,
                    value: _times[f.key],
                    onChanged: (v) => setState(() => _times[f.key] = v),
                    validator: (v) => _srv[f.key] ?? (v == null ? '${f.label} wajib diisi' : null),
                  )
                else
                  AppTextField(
                    label: f.label,
                    required: f.required,
                    controller: _ctrl[f.key],
                    hint: f.hint,
                    maxLines: f.type == FT.multiline ? 3 : 1,
                    keyboardType: f.type == FT.integer
                        ? TextInputType.number
                        : (f.type == FT.decimal ? const TextInputType.numberWithOptions(decimal: true, signed: true) : null),
                    validator: (v) => _srv[f.key] ?? (f.validator != null ? f.validator!(v) : (f.required ? V.required(f.label)(v) : null)),
                  ),
              if (cfg.title == 'Shifts')
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text('Jika jam selesai lebih kecil dari jam mulai, shift dianggap melewati tengah malam.', style: AppText.caption),
                ),
              PrimaryButton('Save', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
