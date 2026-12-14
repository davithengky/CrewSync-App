import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/data/auth_provider.dart';

class NavTab {
  final String path, label;
  final IconData icon, activeIcon;
  const NavTab(this.path, this.label, this.icon, this.activeIcon);
}

const _home = NavTab(Routes.home, 'Home', Icons.home_outlined, Icons.home_rounded);
const _dash = NavTab(Routes.home, 'Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard);
const _emps = NavTab(Routes.employees, 'Employees', Icons.badge_outlined, Icons.badge);
const _team = NavTab(Routes.team, 'My Team', Icons.groups_outlined, Icons.groups);
const _sched = NavTab(Routes.schedules, 'Schedule', Icons.calendar_month_outlined, Icons.calendar_month);
const _att = NavTab(Routes.attendance, 'Attendance', Icons.fingerprint, Icons.fingerprint);
const _tasks = NavTab(Routes.tasks, 'Tasks', Icons.checklist_outlined, Icons.checklist);
const _more = NavTab(Routes.more, 'More', Icons.grid_view_outlined, Icons.grid_view_rounded);
const _prof = NavTab(Routes.profile, 'Profile', Icons.person_outline, Icons.person);

List<NavTab> tabsFor(String role) {
  switch (role) {
    case 'owner':
    case 'hr':
      return const [_dash, _emps, _sched, _att, _more];
    case 'supervisor':
      return const [_dash, _team, _sched, _tasks, _more];
    default:
      return const [_home, _sched, _att, _tasks, _prof];
  }
}

class AppShell extends ConsumerWidget {
  final Widget child;
  final String location;
  const AppShell({super.key, required this.child, required this.location});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider.select((s) => s.user?.role)) ?? 'employee';
    final tabs = tabsFor(role);
    var idx = tabs.indexWhere((t) => location.startsWith(t.path));
    if (idx < 0) idx = tabs.length - 1; // halaman di bawah "More" (mis. /profile) -> More
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        Expanded(child: child),
        if (!keyboard) _FloatingNav(tabs: tabs, index: idx, onTap: (i) => context.go(tabs[i].path)),
      ]),
    );
  }
}

/// Navigasi bawah melayang: pill putih terpisah dari tepi layar, item aktif berupa pill navy + label.
class _FloatingNav extends StatelessWidget {
  final List<NavTab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  const _FloatingNav({required this.tabs, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < tabs.length; i++)
                i == index
                    ? Flexible(
                        child: Semantics(
                          selected: true,
                          label: tabs[i].label,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(20)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(tabs[i].activeIcon, size: 20, color: Colors.white),
                              const SizedBox(width: 6),
                              Flexible(child: Text(tabs[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodySemi.copyWith(color: Colors.white, fontSize: 13))),
                            ]),
                          ),
                        ),
                      )
                    : Semantics(
                        button: true,
                        label: tabs[i].label,
                        child: InkResponse(
                          onTap: () => onTap(i),
                          radius: 26,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                            child: Icon(tabs[i].icon, size: 22, color: AppColors.textMuted),
                          ),
                        ),
                      ),
            ],
          ),
        ),
      ),
    );
  }
}

class MorePage extends ConsumerWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(authProvider).user!;
    final role = u.role;
    SettingsTile t(IconData i, String title, String path, {String? sub}) =>
        SettingsTile(i, title, subtitle: sub, onTap: () => context.push(path));
    final groups = <String, List<SettingsTile>>{};
    if (role == 'owner' || role == 'hr') {
      groups['Laporan & evaluasi'] = [
        t(Icons.insights_rounded, 'Reports', Routes.reports, sub: 'Absensi, jadwal, tugas, cuti, kinerja'),
        t(Icons.emoji_events_outlined, 'Performance', Routes.performance),
        t(Icons.event_note_rounded, 'Leave Management', Routes.leave),
        t(Icons.fact_check_outlined, 'Attendance Corrections', '/attendance/corrections', sub: 'Tinjau koreksi absensi tim'),
      ];
      groups['Data master'] = [
        t(Icons.apartment_rounded, 'Departments', '/manage/departments'),
        t(Icons.work_outline_rounded, 'Positions', '/manage/positions'),
        t(Icons.place_outlined, 'Work Locations', '/manage/work-locations'),
        t(Icons.schedule_rounded, 'Shifts', '/manage/shifts'),
      ];
      groups['Lainnya'] = [
        if (role == 'owner') t(Icons.checklist_rounded, 'Tasks', Routes.tasks),
        t(Icons.notifications_none_rounded, 'Notifications', Routes.notifications),
        t(Icons.history_rounded, 'Audit Logs', Routes.audit, sub: 'Jejak aktivitas penting'),
      ];
    } else {
      groups['Pekerjaan'] = [
        t(Icons.fingerprint_rounded, 'Attendance', Routes.attendance, sub: 'Absensi tim hari ini'),
        t(Icons.fact_check_outlined, 'Attendance Corrections', '/attendance/corrections', sub: 'Tinjau koreksi absensi tim'),
        t(Icons.rate_review_outlined, 'Task Reviews', '/tasks?status=submitted', sub: 'Tugas menunggu review'),
        t(Icons.event_note_rounded, u.isApprover ? 'Leave Approvals' : 'Leave Request', Routes.leave),
        t(Icons.emoji_events_outlined, 'Performance Reviews', Routes.performance),
        t(Icons.insights_rounded, 'Reports', Routes.reports),
      ];
      groups['Lainnya'] = [t(Icons.notifications_none_rounded, 'Notifications', Routes.notifications)];
    }
    return Scaffold(
      appBar: crewAppBar('More'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.pageH, AppSpace.sm, AppSpace.pageH, 24),
        children: [
          AppCard(
            onTap: () => context.push(Routes.profile),
            child: Row(children: [
              AppAvatar(u.name, size: 54, strong: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.name, style: AppText.h3.copyWith(fontSize: 16)),
                  Text('${u.roleLabel} • ${u.code ?? ''}', style: AppText.caption),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ]),
          ),
          const SizedBox(height: 24),
          for (final g in groups.entries) SettingsGroup(title: g.key, items: g.value),
        ],
      ),
    );
  }
}
