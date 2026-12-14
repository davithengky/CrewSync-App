import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../data/attendance_repository.dart';

/// Detail satu transaksi absensi + riwayat pengajuan koreksinya.
class AttendanceDetailPage extends ConsumerWidget {
  final int id;
  const AttendanceDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(attendanceDetailProvider(id));
    final corrections = ref.watch(correctionsProvider(Q({'attendance_id': '$id'})));
    final u = ref.watch(authProvider).user!;
    final myId = u.employeeId ?? u.id;

    return Scaffold(
      appBar: crewAppBar('Detail Absensi'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(attendanceDetailProvider(id));
          await ref.read(attendanceDetailProvider(id).future);
          ref.invalidate(correctionsProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 40),
          children: [
            AsyncView<Attendance>(
              value: async,
              onRetry: () => ref.invalidate(attendanceDetailProvider(id)),
              builder: (a) {
                final mine = a.employee?.id == myId;
                final list = corrections.valueOrNull ?? const <AttendanceCorrection>[];
                final pending = list.where((r) => r.pending).firstOrNull;
                final s = a.schedule;
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        AppAvatar(a.employee?.name ?? '-', size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.employee?.name ?? '-', style: AppText.bodySemi),
                            Text('${a.department?.name ?? '-'} • ${a.employee?.code ?? '-'}', style: AppText.caption),
                          ]),
                        ),
                        StatusBadge(a.status, compact: true),
                      ]),
                      const Divider(height: 28, color: AppColors.border),
                      InfoRow('Tanggal', s == null ? Fmt.date(a.checkInAt) : Fmt.dateLong(s.workDate), icon: Icons.event_outlined),
                      InfoRow('Shift & jadwal', s == null ? '-' : '${s.shift?.name ?? '-'} • ${s.timeRange}', icon: Icons.schedule_outlined),
                      InfoRow('Lokasi kerja', s?.location?.name, icon: Icons.place_outlined),
                      InfoRow('Check-in', a.checkInAt == null ? '-' : '${Fmt.time(a.checkInAt)} • ${Fmt.date(a.checkInAt)}', icon: Icons.login_rounded),
                      InfoRow('Check-out', a.checkOutAt == null ? '-' : '${Fmt.time(a.checkOutAt)} • ${Fmt.date(a.checkOutAt)}', icon: Icons.logout_rounded),
                      if (a.distance != null)
                        InfoRow('Jarak check-in', '${a.distance!.toStringAsFixed(0)} m dari titik lokasi', icon: Icons.radar),
                      if (a.checkInAccuracy != null)
                        InfoRow('Akurasi GPS', '±${a.checkInAccuracy!.toStringAsFixed(0)} m', icon: Icons.gps_fixed),
                      if ((a.notes ?? '').isNotEmpty) InfoRow('Catatan', a.notes, icon: Icons.notes_outlined),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: Text('Riwayat koreksi', style: AppText.h3.copyWith(fontSize: 16))),
                    if (list.isNotEmpty) Text('${list.length} pengajuan', style: AppText.caption),
                  ]),
                  const SizedBox(height: 12),
                  if (corrections.isLoading)
                    const SkeletonList(count: 2)
                  else if (list.isEmpty)
                    Text('Belum ada pengajuan koreksi untuk absensi ini.', style: AppText.secondary)
                  else
                    for (final r in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _CorrectionCard(r, onTap: () => context.push('/attendance/corrections/${r.id}')),
                      ),
                  if (mine && a.status != 'corrected') ...[
                    const SizedBox(height: 8),
                    if (pending != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.input)),
                        child: Row(children: [
                          const Icon(Icons.hourglass_top_rounded, size: 20, color: AppColors.warning),
                          const SizedBox(width: 10),
                          Expanded(child: Text('Pengajuan koreksi Anda sedang menunggu review HR/supervisor.', style: AppText.body.copyWith(color: AppColors.warning))),
                        ]),
                      )
                    else
                      PrimaryButton('Ajukan koreksi absensi', icon: Icons.edit_calendar_outlined,
                          onPressed: () => context.push('/attendance/$id/correct').then((_) {
                            ref.invalidate(attendanceDetailProvider(id));
                            ref.invalidate(correctionsProvider);
                          })),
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

/// Form pengajuan koreksi jam masuk/keluar oleh karyawan.
class CorrectionFormPage extends ConsumerWidget {
  final int attendanceId;
  const CorrectionFormPage({super.key, required this.attendanceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(attendanceDetailProvider(attendanceId));
    return Scaffold(
      appBar: crewAppBar('Ajukan Koreksi'),
      body: AsyncView<Attendance>(
        value: async,
        onRetry: () => ref.invalidate(attendanceDetailProvider(attendanceId)),
        builder: (a) => _CorrectionForm(a),
      ),
    );
  }
}

class _CorrectionForm extends ConsumerStatefulWidget {
  final Attendance attendance;
  const _CorrectionForm(this.attendance);
  @override
  ConsumerState<_CorrectionForm> createState() => _CorrectionFormState();
}

class _CorrectionFormState extends ConsumerState<_CorrectionForm> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  bool _fixIn = false, _fixOut = true, _saving = false;
  late DateTime _inDate, _outDate;
  late TimeOfDay _inTime, _outTime;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.attendance;
    final s = a.schedule;
    final inAt = a.checkInAt ?? s?.startAt ?? DateTime.now();
    final outAt = a.checkOutAt ?? s?.endAt ?? DateTime.now();
    _inDate = DateTime(inAt.year, inAt.month, inAt.day);
    _outDate = DateTime(outAt.year, outAt.month, outAt.day);
    _inTime = TimeOfDay(hour: inAt.hour, minute: inAt.minute);
    _outTime = TimeOfDay(hour: outAt.hour, minute: outAt.minute);
    // Default: koreksi bagian yang belum tercatat.
    _fixOut = a.checkOutAt == null;
    _fixIn = !_fixOut;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  DateTime _combine(DateTime d, TimeOfDay t) => DateTime(d.year, d.month, d.day, t.hour, t.minute);

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (!_fixIn && !_fixOut) {
      setState(() => _error = 'Pilih minimal satu jam yang ingin dikoreksi (masuk atau keluar).');
      return;
    }
    final ci = _fixIn ? _combine(_inDate, _inTime) : null;
    final co = _fixOut ? _combine(_outDate, _outTime) : null;
    if (ci != null && co != null && !co.isAfter(ci)) {
      setState(() => _error = 'Jam keluar harus setelah jam masuk.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(attendanceRepoProvider).requestCorrection(widget.attendance.id!, {
        'reason': _reason.text.trim(),
        'requested_check_in_at': ci?.toIso8601String(),
        'requested_check_out_at': co?.toIso8601String(),
      });
      ref.invalidate(correctionsProvider);
      ref.invalidate(attendanceDetailProvider(widget.attendance.id!));
      ref.invalidate(historyProvider);
      ref.invalidate(monitorProvider);
      if (!mounted) return;
      showSnack(context, 'Pengajuan koreksi terkirim dan menunggu review');
      context.pop();
    } on ApiException catch (e) {
      setState(() => _error = e.errors.isNotEmpty ? e.errors.values.first.first : e.message);
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attendance;
    final s = a.schedule;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.md, AppSpace.pageH, 32),
        children: [
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Absensi yang dikoreksi', style: AppText.label),
              const SizedBox(height: 8),
              InfoRow('Tanggal', s == null ? Fmt.date(a.checkInAt) : Fmt.dateLong(s.workDate), icon: Icons.event_outlined),
              InfoRow('Jam tercatat', 'Masuk ${Fmt.time(a.checkInAt)} • Keluar ${Fmt.time(a.checkOutAt)}', icon: Icons.access_time),
              InfoRow('Shift', s?.timeRange ?? '-', icon: Icons.schedule_outlined),
            ]),
          ),
          const SizedBox(height: 20),
          FormSection(title: 'Perbaikan jam', children: [
            _toggle('Koreksi jam masuk', _fixIn, (v) => setState(() => _fixIn = v)),
            if (_fixIn) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: DateField(label: 'Tanggal masuk', value: _inDate, onChanged: (v) => setState(() => _inDate = v ?? _inDate))),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: TimeField(label: 'Jam masuk', value: _inTime, onChanged: (v) => setState(() => _inTime = v ?? _inTime))),
              ]),
            ],
            _toggle('Koreksi jam keluar', _fixOut, (v) => setState(() => _fixOut = v)),
            if (_fixOut) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: DateField(label: 'Tanggal keluar', value: _outDate, onChanged: (v) => setState(() => _outDate = v ?? _outDate))),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: TimeField(label: 'Jam keluar', value: _outTime, onChanged: (v) => setState(() => _outTime = v ?? _outTime))),
              ]),
            ],
          ]),
          const SizedBox(height: 20),
          FormSection(title: 'Alasan koreksi', children: [
            AppTextField(
              label: 'Alasan',
              required: true,
              controller: _reason,
              maxLines: 4,
              hint: 'mis. Lupa check-out karena shift berakhir lebih lambat.',
              validator: (v) => (v ?? '').trim().isEmpty ? 'Alasan koreksi wajib diisi' : null,
            ),
          ]),
          FormErrorBanner(_error),
          const SizedBox(height: 8),
          PrimaryButton('Kirim pengajuan', icon: Icons.send_rounded, loading: _saving, onPressed: _submit),
          const SizedBox(height: 10),
          Text('Pengajuan akan ditinjau HR atau supervisor. Data absensi berubah setelah disetujui.',
              style: AppText.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        onChanged: (v) => onChanged(v ?? false),
        activeColor: AppColors.navy,
        controlAffinity: ListTileControlAffinity.trailing,
        title: Text(label, style: AppText.bodyMedium),
      );
}

/// Daftar pengajuan koreksi. Karyawan melihat pengajuannya, approver melihat tim.
class CorrectionsPage extends ConsumerStatefulWidget {
  const CorrectionsPage({super.key});
  @override
  ConsumerState<CorrectionsPage> createState() => _CorrectionsPageState();
}

class _CorrectionsPageState extends ConsumerState<CorrectionsPage> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(authProvider).user!;
    final reviewer = u.isApprover;
    final q = Q({if (reviewer) 'reviewer': '1', if (!reviewer) 'mine': '1', if (_status != null) 'status': _status!});
    final async = ref.watch(correctionsProvider(q));
    return Scaffold(
      appBar: crewAppBar('Koreksi Absensi'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(correctionsProvider);
          await ref.read(correctionsProvider(q).future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.md, AppSpace.pageH, 32),
          children: [
            Text(reviewer ? 'Tinjau pengajuan koreksi absensi dari tim Anda.' : 'Riwayat pengajuan koreksi absensi Anda.',
                style: AppText.secondary),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final e in const [['', 'Semua'], ['pending', 'Pending'], ['approved', 'Disetujui'], ['rejected', 'Ditolak']])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e[1]),
                      selected: (_status ?? '') == e[0],
                      showCheckmark: false,
                      selectedColor: AppColors.navy,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                      labelStyle: AppText.captionMedium.copyWith(color: (_status ?? '') == e[0] ? Colors.white : AppColors.textSecondary),
                      onSelected: (_) => setState(() => _status = e[0].isEmpty ? null : e[0]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            ...async.when(
              skipLoadingOnRefresh: true,
              loading: () => [const SkeletonList(count: 3)],
              error: (e, _) => [ErrorState(error: e, onRetry: () => ref.invalidate(correctionsProvider))],
              data: (l) => l.isEmpty
                  ? [
                      const EmptyState(
                        icon: Icons.fact_check_outlined,
                        title: 'Tidak ada pengajuan koreksi',
                        message: 'Pengajuan koreksi absensi akan tampil di sini.',
                      )
                    ]
                  : [
                      for (final r in l)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CorrectionCard(r, onTap: () => context.push('/attendance/corrections/${r.id}').then((_) {
                            ref.invalidate(correctionsProvider);
                          })),
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CorrectionCard extends StatelessWidget {
  final AttendanceCorrection r;
  final VoidCallback? onTap;
  const _CorrectionCard(this.r, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = r.attendance;
    final s = a?.schedule;
    final req = [
      if (r.requestedCheckInAt != null) 'Masuk ${Fmt.time(r.requestedCheckInAt)}',
      if (r.requestedCheckOutAt != null) 'Keluar ${Fmt.time(r.requestedCheckOutAt)}',
    ].join(' • ');
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AppAvatar(r.employee.name, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.employee.name, style: AppText.bodySemi),
              Text(s == null ? 'Absensi #${r.attendanceId}' : '${Fmt.dateLong(s.workDate)} • ${s.shift?.name ?? '-'}', style: AppText.caption),
            ]),
          ),
          StatusBadge(r.status, compact: true),
        ]),
        const SizedBox(height: 10),
        if (req.isNotEmpty) ...[
          Row(children: [
            const Icon(Icons.edit_calendar_outlined, size: 15, color: AppColors.info),
            const SizedBox(width: 6),
            Expanded(child: Text('Diajukan: $req', style: AppText.caption.copyWith(color: AppColors.info))),
          ]),
          const SizedBox(height: 6),
        ],
        Text(r.reason, style: AppText.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8),
        Row(children: [
          Text('Diajukan ${Fmt.dateTime(r.createdAt)}', style: AppText.muted),
          const Spacer(),
          if (onTap != null) const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textMuted),
        ]),
      ]),
    );
  }
}

class CorrectionDetailPage extends ConsumerStatefulWidget {
  final int id;
  const CorrectionDetailPage({super.key, required this.id});
  @override
  ConsumerState<CorrectionDetailPage> createState() => _CorrectionDetailPageState();
}

class _CorrectionDetailPageState extends ConsumerState<CorrectionDetailPage> {
  bool _busy = false;

  Future<void> _decide({required bool approve}) async {
    String? note;
    if (approve) {
      final ok = await confirmDialog(context,
          title: 'Setujui koreksi?',
          message: 'Jam absensi karyawan akan diperbarui sesuai pengajuan dan status menjadi Corrected.',
          confirmLabel: 'Setujui');
      if (!ok) return;
    } else {
      note = await reasonDialog(context,
          title: 'Tolak koreksi', label: 'Alasan penolakan', confirmLabel: 'Tolak', danger: true);
      if (note == null) return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(attendanceRepoProvider);
      if (approve) {
        await repo.approveCorrection(widget.id, note);
      } else {
        await repo.rejectCorrection(widget.id, note!);
      }
      ref.invalidate(correctionDetailProvider(widget.id));
      ref.invalidate(correctionsProvider);
      ref.invalidate(attendanceDetailProvider);
      ref.invalidate(historyProvider);
      ref.invalidate(monitorProvider);
      if (!mounted) return;
      showSnack(context, approve ? 'Koreksi disetujui' : 'Koreksi ditolak');
      context.pop();
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(correctionDetailProvider(widget.id));
    final u = ref.watch(authProvider).user!;
    return Scaffold(
      appBar: crewAppBar('Detail Koreksi'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(correctionDetailProvider(widget.id).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 40),
          children: [
            AsyncView<AttendanceCorrection>(
              value: async,
              onRetry: () => ref.invalidate(correctionDetailProvider(widget.id)),
              builder: (r) {
                final a = r.attendance;
                final s = a?.schedule;
                final canReview = r.pending && u.isApprover && r.employee.id != (u.employeeId ?? u.id);
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        AppAvatar(r.employee.name, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.employee.name, style: AppText.bodySemi),
                            Text(r.employee.code ?? '-', style: AppText.caption),
                          ]),
                        ),
                        StatusBadge(r.status, compact: true),
                      ]),
                      const Divider(height: 28, color: AppColors.border),
                      InfoRow('Tanggal absensi', s == null ? '-' : Fmt.dateLong(s.workDate), icon: Icons.event_outlined),
                      InfoRow('Shift', s == null ? '-' : '${s.shift?.name ?? '-'} • ${s.timeRange}', icon: Icons.schedule_outlined),
                      InfoRow('Jam tercatat', 'Masuk ${Fmt.time(a?.checkInAt)} • Keluar ${Fmt.time(a?.checkOutAt)}', icon: Icons.access_time),
                      InfoRow('Diajukan masuk', r.requestedCheckInAt == null ? '-' : Fmt.dateTime(r.requestedCheckInAt), icon: Icons.login_rounded),
                      InfoRow('Diajukan keluar', r.requestedCheckOutAt == null ? '-' : Fmt.dateTime(r.requestedCheckOutAt), icon: Icons.logout_rounded),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Alasan pengajuan', style: AppText.label),
                      const SizedBox(height: 6),
                      Text(r.reason, style: AppText.body),
                      if ((r.reviewNote ?? '').isNotEmpty) ...[
                        const Divider(height: 24, color: AppColors.border),
                        Text('Catatan review', style: AppText.label),
                        const SizedBox(height: 4),
                        Text(r.reviewNote!, style: AppText.body),
                      ],
                      if (r.reviewer != null) ...[
                        const Divider(height: 24, color: AppColors.border),
                        InfoRow('Direview oleh', r.reviewer, icon: Icons.person_outline),
                        InfoRow('Waktu review', Fmt.dateTime(r.reviewedAt), icon: Icons.event_available_outlined),
                      ],
                      const SizedBox(height: 6),
                      Text('Diajukan ${Fmt.dateTime(r.createdAt)}', style: AppText.muted),
                    ]),
                  ),
                  if (canReview) ...[
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                        child: SecondaryButton('Tolak', icon: Icons.close, danger: true,
                            onPressed: _busy ? null : () => _decide(approve: false)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton('Setujui', icon: Icons.check, loading: _busy,
                            onPressed: () => _decide(approve: true)),
                      ),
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
