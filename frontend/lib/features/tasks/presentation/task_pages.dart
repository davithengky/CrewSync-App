import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/config/app_config.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/lookups.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/data/auth_provider.dart';
import '../../dashboard/data/dashboard_provider.dart';
import '../data/task_repository.dart';
import 'image_preview.dart';

void _refreshTasks(WidgetRef ref, [int? id]) {
  ref.invalidate(tasksProvider);
  ref.invalidate(dashboardProvider);
  if (id != null) ref.invalidate(taskDetailProvider(id));
}

class TasksPage extends ConsumerStatefulWidget {
  final String? initialStatus;
  const TasksPage({super.key, this.initialStatus});
  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  late Q _q = Q({if (widget.initialStatus != null) 'status': widget.initialStatus!});

  static const _statusChips = [
    ['', 'All'], ['todo', 'To Do'], ['in_progress', 'In Progress'], ['submitted', 'Submitted'], ['revision_requested', 'Revision'], ['approved', 'Approved'],
  ];

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(authProvider).user!;
    final canCreate = u.role == 'supervisor' || u.role == 'owner';
    final st = ref.watch(tasksProvider(_q));
    final n = ref.read(tasksProvider(_q).notifier);
    return Scaffold(
      appBar: crewAppBar(u.role == 'employee' ? 'My Tasks' : 'Tasks'),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/tasks/new').then((_) => _refreshTasks(ref)),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_task),
              label: Text('Create Task', style: AppText.button),
            )
          : null,
      body: PagedListView<Task>(
        state: st,
        onRefresh: n.refresh,
        onLoadMore: n.loadMore,
        header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final c in _statusChips)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c[1]),
                    selected: (_q['status'] ?? '') == c[0],
                    showCheckmark: false,
                    selectedColor: AppColors.navy,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: AppText.captionMedium.copyWith(color: (_q['status'] ?? '') == c[0] ? Colors.white : AppColors.textSecondary),
                    onSelected: (_) => setState(() => _q = _q.set('status', c[0])),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              FilterChipButton('Priority', _q['priority'] == null ? null : Fmt.humanize(_q['priority']!), () async {
                final r = await showSelectSheet<String>(context, title: 'Priority', allowClear: true, selected: _q['priority'],
                    options: const [Opt('low', 'Low'), Opt('medium', 'Medium'), Opt('high', 'High'), Opt('urgent', 'Urgent')]);
                if (r != null) setState(() => _q = _q.set('priority', r.value));
              }, onClear: () => setState(() => _q = _q.set('priority', null))),
              FilterChipButton('Deadline', _q['deadline'] == null ? null : {'overdue': 'Terlambat', 'today': 'Hari ini', 'week': '7 hari ke depan'}[_q['deadline']], () async {
                final r = await showSelectSheet<String>(context, title: 'Deadline', allowClear: true, selected: _q['deadline'],
                    options: const [Opt('overdue', 'Terlambat'), Opt('today', 'Hari ini'), Opt('week', '7 hari ke depan')]);
                if (r != null) setState(() => _q = _q.set('deadline', r.value));
              }, onClear: () => setState(() => _q = _q.set('deadline', null))),
            ]),
          ),
          const SizedBox(height: 12),
        ]),
        empty: EmptyState(
          icon: Icons.checklist,
          title: 'Belum ada tugas',
          message: _q.m.isEmpty ? 'Tugas yang diberikan akan tampil di sini.' : 'Tidak ada tugas yang cocok dengan filter.',
          actionLabel: canCreate && _q.m.isEmpty ? 'Buat tugas' : null,
          onAction: () => context.push('/tasks/new').then((_) => _refreshTasks(ref)),
        ),
        itemBuilder: (c, t) {
          final mine = u.role == 'employee';
          final status = mine && t.assignments.isNotEmpty ? t.assignments.first.status : t.status;
          return AppCard(
            onTap: () => context.push('/tasks/${t.id}').then((_) => _refreshTasks(ref)),
            padding: EdgeInsets.zero,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 5, color: statusColor(t.priority)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(t.title, style: AppText.bodySemi, maxLines: 2, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                StatusBadge(t.priority, compact: true),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.flag_outlined, size: 15, color: t.overdue ? AppColors.danger : AppColors.textMuted),
                const SizedBox(width: 4),
                Expanded(
                    child: Text(t.dueAt == null ? 'Tanpa deadline' : '${Fmt.dateTime(t.dueAt)}${t.overdue ? ' • Terlambat' : ''}',
                        style: AppText.caption.copyWith(color: t.overdue ? AppColors.danger : AppColors.textSecondary))),
                StatusBadge(status, compact: true),
              ]),
              if (!mine) ...[
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.people_outline, size: 15, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Expanded(child: Text(t.assignments.map((a) => a.employee.name.split(' ').first).join(', '), style: AppText.caption, overflow: TextOverflow.ellipsis)),
                ]),
              ],
            ]),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class TaskDetailPage extends ConsumerWidget {
  final int id;
  const TaskDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(taskDetailProvider(id));
    final u = ref.watch(authProvider).user!;
    return Scaffold(
      appBar: crewAppBar('Task Detail'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(taskDetailProvider(id).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 40),
          children: [
            AsyncView<Task>(
              value: async,
              onRetry: () => ref.invalidate(taskDetailProvider(id)),
              builder: (t) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text(t.title, style: AppText.h3)), StatusBadge(t.priority, compact: true)]),
                    if ((t.description ?? '').isNotEmpty) ...[const SizedBox(height: 8), Text(t.description!, style: AppText.body)],
                    const Divider(height: 28, color: AppColors.border),
                    InfoRow('Deadline', t.dueAt == null ? 'Tanpa deadline' : Fmt.dateTime(t.dueAt), icon: Icons.flag_outlined),
                    InfoRow('Lokasi', t.location?.name, icon: Icons.place_outlined),
                    InfoRow('Dibuat oleh', t.createdBy?.name, icon: Icons.person_outline),
                  ]),
                ),
                const SizedBox(height: 20),
                Text(u.role == 'employee' ? 'Penugasan saya' : 'Penerima tugas (${t.assignments.length})', style: AppText.h3.copyWith(fontSize: 16)),
                if (u.role == 'owner' || u.role == 'supervisor') ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: SecondaryButton('Edit tugas', icon: Icons.edit_outlined,
                          onPressed: () => context.push('/tasks/${t.id}/edit').then((_) => _refreshTasks(ref, t.id))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SecondaryButton('Tambah penerima', icon: Icons.person_add_alt_1_outlined,
                          onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                showDragHandle: true,
                                builder: (_) => _AddRecipientsSheet(t),
                              )),
                    ),
                  ]),
                ],
                const SizedBox(height: 12),
                for (final a in t.assignments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _AssignmentCard(task: t, a: a, role: u.role, myEmployeeId: u.employeeId ?? u.id),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentCard extends ConsumerStatefulWidget {
  final Task task;
  final Assignment a;
  final String role;
  final int myEmployeeId;
  const _AssignmentCard({required this.task, required this.a, required this.role, required this.myEmployeeId});
  @override
  ConsumerState<_AssignmentCard> createState() => _AssignmentCardState();
}

class _AssignmentCardState extends ConsumerState<_AssignmentCard> {
  late final _note = TextEditingController(text: widget.a.submissionNote ?? '');
  final _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _comment.dispose();
    super.dispose();
  }

  bool get _mine => widget.a.employee.id == widget.myEmployeeId && widget.role == 'employee';
  bool get _canReview => widget.role == 'supervisor' || widget.role == 'owner';

  Future<void> _do(Future<void> Function() fn, String ok) async {
    setState(() => _busy = true);
    try {
      await fn();
      _refreshTasks(ref, widget.task.id);
      if (mounted) showSnack(context, ok);
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final f = await ImagePicker().pickImage(source: src, maxWidth: 1800, imageQuality: 85);
      if (f == null) return;
      final ext = f.name.split('.').last.toLowerCase();
      final size = await f.length();
      if (!AppConfig.allowedUploadExt.contains(ext)) {
        if (mounted) showSnack(context, 'Format file tidak didukung. Gunakan JPG, PNG, atau WEBP.', error: true);
        return;
      }
      if (size > AppConfig.maxUploadBytes) {
        if (mounted) showSnack(context, 'Ukuran file ${Fmt.bytes(size)} melebihi batas 5 MB.', error: true);
        return;
      }
      setState(() => _busy = true);
      final at = await ref.read(taskRepoProvider).upload(widget.a.id, f.path, f.name);
      ref.read(localPreviewProvider.notifier).update((m) => {...m, at.id: f.path});
      _refreshTasks(ref, widget.task.id);
      if (mounted) showSnack(context, 'Bukti berhasil diunggah');
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final repo = ref.read(taskRepoProvider);
    final previews = ref.watch(localPreviewProvider);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AppAvatar(a.employee.name, size: 38),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.employee.name, style: AppText.bodySemi),
            Text(a.submittedAt != null ? 'Dikirim ${Fmt.dateTime(a.submittedAt)}' : (a.startedAt != null ? 'Dimulai ${Fmt.dateTime(a.startedAt)}' : 'Belum dimulai'), style: AppText.caption),
          ])),
          StatusBadge(a.status, compact: true),
        ]),
        const SizedBox(height: 16),
        StatusStepper(
          steps: const ['To Do', 'In Progress', 'Submitted', 'Approved'],
          current: const {'todo': 0, 'in_progress': 1, 'revision_requested': 1, 'submitted': 2, 'approved': 3}[a.status] ?? 0,
          failed: a.status == 'revision_requested',
        ),
        if (a.status == 'revision_requested' && (a.reviewNote ?? '').isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(10)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.replay, size: 18, color: AppColors.warning),
              const SizedBox(width: 8),
              Expanded(child: Text('Catatan revisi: ${a.reviewNote}', style: AppText.body.copyWith(color: AppColors.warning))),
            ]),
          ),
        ],
        if ((a.submissionNote ?? '').isNotEmpty && !(_mine && a.status == 'in_progress')) ...[
          const SizedBox(height: 12),
          Text('Catatan pengiriman', style: AppText.label),
          const SizedBox(height: 4),
          Text(a.submissionNote!, style: AppText.body),
        ],
        if (a.attachments.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Bukti penyelesaian (${a.attachments.length})', style: AppText.label),
          const SizedBox(height: 8),
          for (final at in a.attachments)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                GestureDetector(
                  onTap: previews[at.id] != null && checkPreviewExists(previews[at.id])
                      ? () => showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                  child: buildPreviewImage(previews[at.id]!, fit: BoxFit.contain),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(children: [
                                    Expanded(child: Text(at.name, style: AppText.bodyMedium, overflow: TextOverflow.ellipsis)),
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
                                  ]),
                                ),
                              ]),
                            ),
                          )
                      : null,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: previews[at.id] != null && checkPreviewExists(previews[at.id])
                        ? buildPreviewImage(previews[at.id]!, width: 48, height: 48, fit: BoxFit.cover)
                        : Container(width: 48, height: 48, color: AppColors.primaryLight, child: const Icon(Icons.image_outlined, color: AppColors.primary)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(at.name, style: AppText.bodyMedium, overflow: TextOverflow.ellipsis),
                  Text(Fmt.bytes(at.size), style: AppText.caption),
                ])),
                if (_mine && a.status == 'in_progress')
                  IconButton(
                    tooltip: 'Hapus bukti',
                    onPressed: _busy
                        ? null
                        : () async {
                            final ok = await confirmDialog(context,
                                title: 'Hapus bukti?', message: '"${at.name}" akan dihapus dari tugas ini.', confirmLabel: 'Hapus', danger: true);
                            if (ok && mounted) _do(() => repo.deleteAttachment(at.id), 'Bukti dihapus');
                          },
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                  ),
              ]),
            ),
        ],
        // ---- aksi karyawan ----
        if (_mine && (a.status == 'todo' || a.status == 'revision_requested')) ...[
          const SizedBox(height: 14),
          PrimaryButton(a.status == 'todo' ? 'Start Task' : 'Start Revision', icon: Icons.play_arrow, loading: _busy, onPressed: () => _do(() => repo.start(a.id), 'Tugas dimulai')),
        ],
        if (_mine && a.status == 'in_progress') ...[
          const SizedBox(height: 14),
          Text('Upload Evidence', style: AppText.label),
          const SizedBox(height: 4),
          Text('JPG/PNG/WEBP, maksimal 5 MB per file.', style: AppText.caption),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: SecondaryButton('Kamera', icon: Icons.photo_camera_outlined, onPressed: _busy ? null : () => _pick(ImageSource.camera))),
            const SizedBox(width: 10),
            Expanded(child: SecondaryButton('Galeri', icon: Icons.photo_library_outlined, onPressed: _busy ? null : () => _pick(ImageSource.gallery))),
          ]),
          const SizedBox(height: 14),
          AppTextField(label: 'Catatan', controller: _note, maxLines: 3, hint: 'Ringkasan hasil pekerjaan (opsional)'),
          PrimaryButton('Submit Task', icon: Icons.send, loading: _busy, onPressed: () {
            if (a.attachments.isEmpty) {
              showSnack(context, 'Unggah minimal satu bukti sebelum mengirim tugas.', error: true);
              return;
            }
            _do(() => repo.submit(a.id, _note.text.trim()), 'Tugas berhasil dikirim');
          }),
        ],
        if (_mine && a.status == 'submitted') ...[
          const SizedBox(height: 12),
          Text('Menunggu review supervisor.', style: AppText.caption),
        ],
        // ---- aksi reviewer ----
        if (_canReview && a.status == 'submitted') ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: SecondaryButton('Request Revision', icon: Icons.replay, onPressed: _busy ? null : () async {
                final note = await reasonDialog(context, title: 'Minta revisi', label: 'Catatan revisi untuk ${a.employee.name}', confirmLabel: 'Kirim revisi');
                if (note != null && mounted) _do(() => repo.requestRevision(a.id, note), 'Permintaan revisi dikirim');
              }),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton('Approve', icon: Icons.check, loading: _busy, onPressed: () async {
                final ok = await confirmDialog(context, title: 'Setujui tugas?', message: 'Hasil kerja ${a.employee.name} akan ditandai Approved.', confirmLabel: 'Approve');
                if (ok && mounted) _do(() => repo.approve(a.id), 'Tugas disetujui');
              }),
            ),
          ]),
        ],
        const Divider(height: 28, color: AppColors.border),
        _Comments(a.id, _comment),
      ]),
    );
  }
}

class _Comments extends ConsumerStatefulWidget {
  final int aid;
  final TextEditingController c;
  const _Comments(this.aid, this.c);
  @override
  ConsumerState<_Comments> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<_Comments> {
  bool _sending = false;

  Future<void> _send() async {
    final t = widget.c.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(taskRepoProvider).addComment(widget.aid, t);
      widget.c.clear();
      ref.invalidate(commentsProvider(widget.aid));
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(commentsProvider(widget.aid));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Comments', style: AppText.label),
      const SizedBox(height: 8),
      async.when(
        loading: () => const SkeletonBox(height: 40),
        error: (e, _) => Text(errorMessage(e), style: AppText.caption.copyWith(color: AppColors.danger)),
        data: (l) => l.isEmpty
            ? Text('Belum ada komentar.', style: AppText.caption)
            : Column(children: [
                for (final c in l)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      AppAvatar(c.author, size: 30),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(10)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [Expanded(child: Text(c.author, style: AppText.captionMedium.copyWith(color: AppColors.navy))), Text(Fmt.relative(c.createdAt), style: AppText.muted)]),
                            const SizedBox(height: 2),
                            Text(c.body, style: AppText.body),
                          ]),
                        ),
                      ),
                    ]),
                  ),
              ]),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: TextField(
            controller: widget.c,
            style: AppText.body,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: inputDeco('Tulis komentar...'),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Kirim komentar',
          onPressed: _sending ? null : _send,
          style: IconButton.styleFrom(backgroundColor: AppColors.primary),
          icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send, size: 18, color: Colors.white),
        ),
      ]),
    ]);
  }
}

class TaskFormPage extends ConsumerStatefulWidget {
  final Task? initial;
  const TaskFormPage({super.key, this.initial});
  @override
  ConsumerState<TaskFormPage> createState() => _TaskFormPageState();
}

/// Memuat tugas lalu membuka form edit dengan data terisi.
class TaskEditPage extends ConsumerWidget {
  final int id;
  const TaskEditPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(taskDetailProvider(id));
    return async.when(
      skipLoadingOnRefresh: true,
      data: (t) => TaskFormPage(initial: t),
      loading: () => Scaffold(
        appBar: crewAppBar('Edit Tugas'),
        body: const Padding(padding: EdgeInsets.all(AppSpace.xl), child: SkeletonList(count: 4)),
      ),
      error: (e, _) => Scaffold(
        appBar: crewAppBar('Edit Tugas'),
        body: ErrorState(error: e, onRetry: () => ref.invalidate(taskDetailProvider(id))),
      ),
    );
  }
}

class _TaskFormPageState extends ConsumerState<TaskFormPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(), _desc = TextEditingController();
  String _priority = 'medium';
  DateTime? _due;
  TimeOfDay? _time = const TimeOfDay(hour: 17, minute: 0);
  int? _loc;
  final Set<int> _ids = {};
  bool _saving = false, _submitted = false;
  String? _error;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final t = widget.initial;
    if (t == null) return;
    _title.text = t.title;
    _desc.text = t.description ?? '';
    _priority = t.priority;
    _loc = t.location?.id;
    if (t.dueAt != null) {
      _due = DateTime(t.dueAt!.year, t.dueAt!.month, t.dueAt!.day);
      _time = TimeOfDay(hour: t.dueAt!.hour, minute: t.dueAt!.minute);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate() || (!_editing && _ids.isEmpty)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    DateTime? due;
    if (_due != null) {
      final t = _time ?? const TimeOfDay(hour: 17, minute: 0);
      due = DateTime(_due!.year, _due!.month, _due!.day, t.hour, t.minute);
    }
    try {
      final body = {
        'title': _title.text.trim(), 'description': _desc.text.trim(), 'priority': _priority,
        'due_at': due?.toIso8601String(), 'work_location_id': _loc,
        if (!_editing) 'employee_ids': _ids.toList(),
      };
      if (_editing) {
        await ref.read(taskRepoProvider).update(widget.initial!.id, body);
      } else {
        await ref.read(taskRepoProvider).create(body);
      }
      _refreshTasks(ref, widget.initial?.id);
      if (!mounted) return;
      showSnack(context, _editing ? 'Tugas berhasil diperbarui' : 'Tugas berhasil dibuat dan dikirim ke penerima');
      context.pop();
    } on ApiException catch (e) {
      setState(() => _error = e.errors.isNotEmpty ? e.errors.values.first.first : e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emps = ref.watch(lookupProvider('/employees'));
    final locs = ref.watch(lookupProvider('/work-locations')).value;
    final me = ref.watch(authProvider).user!;
    return Scaffold(
      appBar: crewAppBar(_editing ? 'Edit Tugas' : 'Buat Tugas'),
      bottomNavigationBar: StickyActionBar(children: [
        PrimaryButton(_editing ? 'Simpan perubahan' : 'Kirim tugas', icon: Icons.send_rounded, loading: _saving, onPressed: _save),
      ]),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
          children: [
            FormErrorBanner(_error),
            FormSection(title: 'Detail tugas', children: [
              AppTextField(label: 'Judul', required: true, controller: _title, hint: 'mis. Rapikan display promo', validator: V.required('Judul')),
              AppTextField(label: 'Deskripsi', controller: _desc, maxLines: 4, hint: 'Instruksi pekerjaan'),
              SelectField<String>(
                label: 'Prioritas', required: true, value: _priority, onChanged: (v) => setState(() => _priority = v ?? 'medium'),
                options: const [Opt('low', 'Low'), Opt('medium', 'Medium'), Opt('high', 'High'), Opt('urgent', 'Urgent')],
              ),
            ]),
            FormSection(title: 'Tenggat & lokasi', children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: DateField(label: 'Tanggal', value: _due, onChanged: (v) => setState(() => _due = v), first: DateTime.now().subtract(const Duration(days: 1)))),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: TimeField(label: 'Jam', value: _time, onChanged: (v) => setState(() => _time = v))),
              ]),
              SelectField<int>(label: 'Lokasi kerja', value: _loc, allowClear: true, hint: 'Opsional', options: toOpts(locs), onChanged: (v) => setState(() => _loc = v)),
            ]),
            if (!_editing)
              FormSection(
                title: 'Penerima tugas',
                subtitle: me.role == 'supervisor' ? 'Hanya anggota tim Anda.' : 'Pilih satu atau lebih penerima.',
                children: [
                  emps.when(
                    loading: () => const Padding(padding: EdgeInsets.only(bottom: 16), child: SkeletonList(count: 2)),
                    error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(lookupProvider('/employees'))),
                    data: (l) {
                      final list = l.where((e) => e['role'] == 'employee').toList();
                      if (list.isEmpty) return Padding(padding: const EdgeInsets.only(bottom: 16), child: Text('Tidak ada karyawan aktif yang dapat ditugaskan.', style: AppText.secondary));
                      return Column(children: [
                        for (final e in list)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _ids.contains(asInt(e['id'])),
                            activeColor: AppColors.navy,
                            controlAffinity: ListTileControlAffinity.trailing,
                            title: Text(asStr(e['name']), style: AppText.bodyMedium),
                            subtitle: Text('${e['employee_code']} • ${asMap(e['position'])['name'] ?? '-'}', style: AppText.caption),
                            secondary: AppAvatar(asStr(e['name']), size: 38),
                            onChanged: (v) => setState(() => v == true ? _ids.add(asInt(e['id'])) : _ids.remove(asInt(e['id']))),
                          ),
                      ]);
                    },
                  ),
                  if (_submitted && _ids.isEmpty)
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Pilih minimal satu penerima tugas', style: AppText.caption.copyWith(color: AppColors.danger))),
                ],
              ),
            if (_editing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Untuk menambah penerima, gunakan tombol "Tambah penerima" pada halaman detail tugas.',
                    style: AppText.caption),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddRecipientsSheet extends ConsumerStatefulWidget {
  final Task task;
  const _AddRecipientsSheet(this.task);
  @override
  ConsumerState<_AddRecipientsSheet> createState() => _AddRecipientsSheetState();
}

class _AddRecipientsSheetState extends ConsumerState<_AddRecipientsSheet> {
  final Set<int> _ids = {};
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_ids.isEmpty) {
      setState(() => _error = 'Pilih minimal satu penerima tugas.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(taskRepoProvider).addAssignments(widget.task.id, _ids.toList());
      _refreshTasks(ref, widget.task.id);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, 'Penerima tugas ditambahkan');
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.task.assignments.map((a) => a.employee.id).toSet();
    final emps = ref.watch(lookupProvider('/employees'));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
            child: Row(children: [
              Expanded(child: Text('Tambah Penerima', style: AppText.h2)),
              Text('${_ids.length} dipilih', style: AppText.caption),
            ]),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: emps.when(
              loading: () => const Padding(padding: EdgeInsets.all(AppSpace.xl), child: SkeletonList(count: 3)),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(lookupProvider('/employees'))),
              data: (l) {
                final list = l
                    .where((e) => e['role'] == 'employee' && !existing.contains(asInt(e['id'])))
                    .toList();
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.group_off_outlined,
                    title: 'Semua karyawan sudah ditugaskan',
                    message: 'Tidak ada karyawan aktif lain yang dapat ditambahkan ke tugas ini.',
                  );
                }
                return ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
                  children: [
                    for (final e in list)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _ids.contains(asInt(e['id'])),
                        activeColor: AppColors.navy,
                        controlAffinity: ListTileControlAffinity.trailing,
                        title: Text(asStr(e['name']), style: AppText.bodyMedium),
                        subtitle: Text('${e['employee_code']} • ${asMap(e['position'])['name'] ?? '-'}', style: AppText.caption),
                        secondary: AppAvatar(asStr(e['name']), size: 38),
                        onChanged: (v) => setState(() => v == true ? _ids.add(asInt(e['id'])) : _ids.remove(asInt(e['id']))),
                      ),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, 12, AppSpace.xl, AppSpace.xl),
            child: Column(children: [
              FormErrorBanner(_error),
              PrimaryButton('Tambahkan penerima', icon: Icons.person_add_alt_1, loading: _saving, onPressed: _submit),
            ]),
          ),
        ]),
      ),
    );
  }
}
