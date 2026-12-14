import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/attendance_pages.dart';
import '../../auth/data/auth_provider.dart';
import '../../notifications/presentation/notification_page.dart';
import '../data/dashboard_provider.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider).user!;
    final async = ref.watch(dashboardProvider);
    Future<void> refresh() async {
      ref.invalidate(todaySchedulesProvider);
      ref.invalidate(dashboardProvider);
      await ref.read(dashboardProvider.future).catchError((_) => <String, dynamic>{});
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.lg, AppSpace.pageH, 24),
            children: [
              _Header(u),
              const SizedBox(height: AppSpace.xl),
              if (u.role == 'employee') const _EmployeeBody(),
              if (u.role != 'employee')
                AsyncView<Map<String, dynamic>>(
                  value: async,
                  onRetry: () => ref.invalidate(dashboardProvider),
                  builder: (d) {
                    switch (u.role) {
                      case 'owner': return _OwnerBody(d);
                      case 'hr': return _HrBody(d);
                      default: return _SupervisorBody(d);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final UserProfile u;
  const _Header(this.u);
  @override
  Widget build(BuildContext context) => Row(children: [
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push('/profile'),
          child: AppAvatar(u.name, size: 46, strong: true),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Fmt.dayDate(DateTime.now()), style: AppText.caption),
            Text(u.name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        const BellButton(),
      ]);
}

int _n(Map<String, dynamic> m, String k) => asInt(m[k]);

// ---------------- OWNER ----------------
class _OwnerBody extends StatelessWidget {
  final Map<String, dynamic> d;
  const _OwnerBody(this.d);
  @override
  Widget build(BuildContext context) {
    final att = asMap(d['attendance']);
    final sch = asMap(d['schedules']);
    final tasks = asMap(d['tasks']);
    final deps = asList(d['departments']).map((e) => asMap(e)).toList();
    final recent = asList(d['recent_activities']).map((e) => asMap(e)).toList();
    final maxDep = deps.fold<int>(1, (m, e) => asInt(e['employees']) > m ? asInt(e['employees']) : m);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TwoCol([
        SummaryCard(label: 'Total Employees', value: '${_n(d, 'total_employees')}', icon: Icons.groups, desc: '${_n(d, 'active_employees')} aktif'),
        SummaryCard(label: 'Present Today', value: '${_n(d, 'present_today')}', icon: Icons.check_circle, color: AppColors.success, bg: AppColors.successLight, desc: 'Sudah check-in'),
        SummaryCard(label: 'Late Today', value: '${_n(d, 'late_today')}', icon: Icons.alarm, color: AppColors.danger, bg: AppColors.dangerLight, desc: 'Melewati grace period'),
        SummaryCard(label: 'Active Tasks', value: '${_n(d, 'active_tasks')}', icon: Icons.checklist, color: AppColors.warning, bg: AppColors.warningLight, desc: 'Belum disetujui'),
      ]),
      const SizedBox(height: 12),
      _AttendanceOverview(att),
      const SizedBox(height: 24),
      const SectionHeader('Schedule overview'),
      TwoCol([
        SummaryCard(label: 'Jadwal hari ini', value: '${_n(sch, 'today')}', icon: Icons.today),
        SummaryCard(label: 'Belum dipublikasi', value: '${_n(sch, 'draft')}', icon: Icons.edit_note, color: AppColors.warning, bg: AppColors.warningLight),
        SummaryCard(label: 'Published', value: '${_n(sch, 'published')}', icon: Icons.public, color: AppColors.info, bg: AppColors.infoLight),
        SummaryCard(label: 'Dibatalkan', value: '${_n(sch, 'cancelled')}', icon: Icons.block, color: AppColors.danger, bg: AppColors.dangerLight),
      ]),
      const SizedBox(height: 12),
      const SectionHeader('Task overview'),
      AppCard(
        child: Column(children: [
          for (final e in const [['todo', 'To Do'], ['in_progress', 'In Progress'], ['submitted', 'Submitted'], ['revision_requested', 'Revision'], ['approved', 'Approved']])
            BarRow(label: e[1], value: _n(tasks, e[0]).toDouble(), max: 1.0 * (tasks.values.fold<int>(1, (m, v) => asInt(v) > m ? asInt(v) : m)), color: statusColor(e[0])),
        ]),
      ),
      const SizedBox(height: 24),
      const SectionHeader('Department summary'),
      AppCard(
        child: Column(children: [
          for (final e in deps)
            BarRow(label: '${e['name']}', value: asInt(e['employees']).toDouble(), max: maxDep.toDouble(), trailing: '${e['present_today']} hadir / ${e['employees']}'),
        ]),
      ),
      const SizedBox(height: 24),
      const SectionHeader('Recent activities'),
      if (recent.isEmpty)
        const EmptyState(icon: Icons.history, title: 'Belum ada aktivitas', message: 'Aktivitas penting akan muncul di sini.')
      else
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < recent.length; i++) ...[
              ListTile(
                leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.bolt, size: 18, color: AppColors.primary)),
                title: Text('${recent[i]['title']}', style: AppText.bodyMedium),
                subtitle: Text('${recent[i]['description']} • ${Fmt.relative(asDate(recent[i]['created_at']))}', style: AppText.caption),
              ),
              if (i < recent.length - 1) const Divider(height: 1, color: AppColors.border),
            ],
          ]),
        ),
    ]);
  }
}

class _AttendanceOverview extends StatelessWidget {
  final Map<String, dynamic> att;
  const _AttendanceOverview(this.att);
  @override
  Widget build(BuildContext context) {
    final segs = [
      Seg('Present', _n(att, 'present').toDouble(), AppColors.success),
      Seg('Late', _n(att, 'late').toDouble(), AppColors.danger),
      Seg('Absent', _n(att, 'absent').toDouble(), AppColors.textMuted),
      Seg('Incomplete', _n(att, 'incomplete').toDouble(), AppColors.warning),
    ];
    final total = segs.fold<double>(0, (a, b) => a + b.value).round();
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Attendance overview', style: AppText.h3.copyWith(fontSize: 16)),
        const SizedBox(height: 14),
        total == 0
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Belum ada jadwal terpublikasi hari ini.', style: AppText.secondary))
            : Row(children: [
                DonutChart(segments: segs, centerValue: '$total', centerLabel: 'jadwal'),
                const SizedBox(width: 20),
                Expanded(child: Legend(segs)),
              ]),
      ]),
    );
  }
}

// ---------------- HR ----------------
class _HrBody extends StatelessWidget {
  final Map<String, dynamic> d;
  const _HrBody(this.d);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TwoCol([
          SummaryCard(label: 'Total Karyawan', value: '${_n(d, 'total_employees')}', icon: Icons.groups, desc: '${_n(d, 'active_employees')} aktif', onTap: () => context.go('/employees')),
          SummaryCard(label: 'Jadwal Hari Ini', value: '${_n(d, 'schedules_today')}', icon: Icons.today, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/schedules')),
          SummaryCard(label: 'Jadwal Draft', value: '${_n(d, 'draft_schedules')}', icon: Icons.edit_note, color: AppColors.warning, bg: AppColors.warningLight, desc: 'Perlu dipublikasi', onTap: () => context.go('/schedules')),
          SummaryCard(label: 'Pengajuan Pending', value: '${_n(d, 'pending_leaves')}', icon: Icons.beach_access, color: AppColors.danger, bg: AppColors.dangerLight, onTap: () => context.push('/leave')),
        ]),
        const SizedBox(height: 12),
        _AttendanceOverview(asMap(d['attendance'])),
        const SizedBox(height: 24),
        const SectionHeader('Quick actions'),
        QuickActions([
          QuickAction('Add Employee', Icons.person_add_alt, () => context.push('/employees/new')),
          QuickAction('Create Schedule', Icons.event_available, () => context.push('/schedules/new')),
          QuickAction('Manage Shift', Icons.schedule, () => context.push('/manage/shifts')),
          QuickAction('View Attendance', Icons.fingerprint, () => context.go('/attendance')),
          QuickAction('Review Leave', Icons.beach_access, () => context.push('/leave')),
          QuickAction('Reports', Icons.insights, () => context.push('/reports')),
        ]),
      ]);
}

// ---------------- SUPERVISOR ----------------
class _SupervisorBody extends StatelessWidget {
  final Map<String, dynamic> d;
  const _SupervisorBody(this.d);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TwoCol([
          SummaryCard(label: 'Anggota Tim', value: '${_n(d, 'team_count')}', icon: Icons.groups, onTap: () => context.go('/team')),
          SummaryCard(label: 'Hadir Hari Ini', value: '${_n(d, 'present_today')}', icon: Icons.check_circle, color: AppColors.success, bg: AppColors.successLight),
          SummaryCard(label: 'Terlambat', value: '${_n(d, 'late_today')}', icon: Icons.alarm, color: AppColors.danger, bg: AppColors.dangerLight),
          SummaryCard(label: 'Tugas Aktif', value: '${_n(d, 'active_tasks')}', icon: Icons.checklist, color: AppColors.info, bg: AppColors.infoLight, onTap: () => context.go('/tasks')),
          SummaryCard(label: 'Menunggu Review', value: '${_n(d, 'pending_task_reviews')}', icon: Icons.rate_review, color: AppColors.warning, bg: AppColors.warningLight, onTap: () => context.push('/tasks?status=submitted')),
          if (asBool(d['can_approve_leave']))
            SummaryCard(label: 'Persetujuan Izin', value: '${_n(d, 'pending_leave_approvals')}', icon: Icons.beach_access, color: AppColors.warning, bg: AppColors.warningLight, onTap: () => context.push('/leave')),
        ]),
        const SizedBox(height: 12),
        _AttendanceOverview(asMap(d['attendance'])),
        const SizedBox(height: 24),
        const SectionHeader('Quick actions'),
        QuickActions([
          QuickAction('Create Task', Icons.add_task, () => context.push('/tasks/new')),
          QuickAction('View Team', Icons.groups, () => context.go('/team')),
          QuickAction('View Schedule', Icons.calendar_month, () => context.go('/schedules')),
          QuickAction('Review Tasks', Icons.rate_review, () => context.push('/tasks?status=submitted')),
          QuickAction('Attendance', Icons.fingerprint, () => context.push('/attendance')),
          QuickAction('Performance', Icons.emoji_events, () => context.push('/performance')),
        ]),
      ]);
}

// ---------------- EMPLOYEE ----------------
class _EmployeeBody extends ConsumerWidget {
  const _EmployeeBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sched = ref.watch(todaySchedulesProvider);
    final dash = ref.watch(dashboardProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AsyncView<List<Schedule>>(
        value: sched,
        onRetry: () => ref.invalidate(todaySchedulesProvider),
        loading: const SkeletonBox(height: 300),
        builder: (l) => AttendanceHeroCard(schedule: pickSchedule(l, now)),
      ),
      const SizedBox(height: 12),
      AsyncView<Map<String, dynamic>>(
        value: dash,
        onRetry: () => ref.invalidate(dashboardProvider),
        builder: (d) {
          final lv = asMap(d['leave']);
          final next = d['next_deadline'] is Map ? asMap(d['next_deadline']) : null;
          final perf = d['performance'] is Map ? asMap(d['performance']) : null;
          final rev = _n(d, 'revision_tasks');
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TwoCol([
              SummaryCard(
                label: 'Tugas aktif',
                value: '${_n(d, 'active_tasks')}',
                icon: Icons.checklist_rounded,
                desc: rev > 0 ? '$rev perlu revisi' : (next != null ? 'Terdekat ${Fmt.time(asDate(next['due_at']))}' : 'Tidak ada revisi'),
                color: rev > 0 ? AppColors.warning : AppColors.primary,
                onTap: () => context.go('/tasks'),
              ),
              SummaryCard(
                label: 'Kinerja',
                value: perf == null ? '-' : asDouble(perf['total_score']).toStringAsFixed(0),
                icon: Icons.trending_up_rounded,
                desc: d['attendance_rate'] == null ? 'Belum ada evaluasi' : 'Kehadiran ${d['attendance_rate']}%',
                color: AppColors.success,
                onTap: () => context.push('/performance'),
              ),
            ]),
            AppCard(
              onTap: () => context.push('/leave'),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: AppColors.softIndigo, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.event_note_rounded, color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Pengajuan izin & cuti', style: AppText.bodySemi),
                    Text('${_n(lv, 'pending')} menunggu • ${_n(lv, 'approved')} disetujui • ${_n(lv, 'rejected')} ditolak', style: AppText.caption),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ]),
            ),
            if (next != null) ...[
              const SizedBox(height: 12),
              AppCard(
                onTap: () => context.push('/tasks/${next['task_id']}'),
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.flag_rounded, color: AppColors.warning, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Deadline terdekat', style: AppText.caption),
                      Text('${next['title']}', style: AppText.bodySemi, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(Fmt.dateTime(asDate(next['due_at'])), style: AppText.caption),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ]),
              ),
            ],
            const SizedBox(height: 20),
            const SectionHeader('Akses cepat'),
            QuickActions([
              QuickAction('Ajukan Izin', Icons.event_busy_outlined, () => context.push('/leave/new')),
              QuickAction('Notifikasi', Icons.notifications_none, () => context.push('/notifications')),
              QuickAction('Performance', Icons.emoji_events_outlined, () => context.push('/performance')),
            ]),
          ]);
        },
      ),
    ]);
  }
}
