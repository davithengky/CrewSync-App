import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/attendance/presentation/attendance_pages.dart';
import '../../features/attendance/presentation/correction_pages.dart';
import '../../features/audit/presentation/audit_page.dart';
import '../../features/auth/data/auth_provider.dart';
import '../../features/auth/presentation/auth_pages.dart';
import '../../features/dashboard/presentation/dashboard_pages.dart';
import '../../features/employees/presentation/employee_pages.dart';
import '../../features/leave/presentation/leave_pages.dart';
import '../../features/notifications/presentation/notification_page.dart';
import '../../features/organization/presentation/manage_page.dart';
import '../../features/performance/presentation/performance_pages.dart';
import '../../features/profile/presentation/profile_pages.dart';
import '../../features/reports/presentation/report_pages.dart';
import '../../features/schedules/presentation/schedule_pages.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/tasks/presentation/task_pages.dart';
import 'route_names.dart';

class _Rule {
  final RegExp re;
  final Set<String> roles;
  _Rule(String p, this.roles) : re = RegExp(p);
}

const _o = 'owner', _h = 'hr', _s = 'supervisor', _e = 'employee';

/// Guard route berdasarkan role. Backend tetap menjadi otorisasi utama.
final _rules = <_Rule>[
  _Rule(r'^/employees/new', {_o, _h}),
  _Rule(r'^/employees/\d+/edit', {_o, _h}),
  _Rule(r'^/employees', {_o, _h, _s}),
  _Rule(r'^/team', {_s}),
  _Rule(r'^/manage', {_o, _h}),
  _Rule(r'^/schedules/new', {_o, _h}),
  _Rule(r'^/schedules/\d+/edit', {_o, _h}),
  _Rule(r'^/tasks/new', {_o, _s}),
  _Rule(r'^/tasks/\d+/edit', {_o, _s}),
  _Rule(r'^/reports', {_o, _h, _s}),
  _Rule(r'^/performance/review', {_o, _h, _s}),
  _Rule(r'^/audit-logs', {_o, _h}),
  _Rule(r'^/more', {_o, _h, _s}),
];

bool canAccess(String role, String path) {
  for (final r in _rules) {
    if (r.re.hasMatch(path)) return r.roles.contains(role);
  }
  return true;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final rootKey = GlobalKey<NavigatorState>();
  final shellKey = GlobalKey<NavigatorState>();

  Page<void> tab(Widget w) => NoTransitionPage<void>(child: w);

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.uri.path;
      if (auth.status == AuthStatus.unknown || auth.status == AuthStatus.failed) {
        return loc == Routes.splash ? null : Routes.splash;
      }
      final isAuthPage = loc == Routes.login || loc == Routes.forgot;
      if (auth.status == AuthStatus.unauthenticated) return isAuthPage ? null : Routes.login;
      if (isAuthPage || loc == Routes.splash || loc == '/') return Routes.home;
      if (!canAccess(auth.user?.role ?? _e, loc)) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashPage()),
      GoRoute(path: Routes.login, builder: (_, __) => const LoginPage()),
      GoRoute(path: Routes.forgot, builder: (_, __) => const ForgotPasswordPage()),
      ShellRoute(
        navigatorKey: shellKey,
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: Routes.home, pageBuilder: (_, __) => tab(const DashboardPage())),
          GoRoute(path: Routes.employees, pageBuilder: (_, __) => tab(const EmployeesPage())),
          GoRoute(path: Routes.team, pageBuilder: (_, __) => tab(const EmployeesPage())),
          GoRoute(path: Routes.schedules, pageBuilder: (_, __) => tab(const SchedulesPage())),
          GoRoute(path: Routes.attendance, pageBuilder: (_, __) => tab(const AttendancePage())),
          GoRoute(
              path: Routes.tasks,
              pageBuilder: (_, s) => tab(TasksPage(initialStatus: s.uri.queryParameters['status']))),
          GoRoute(path: Routes.more, pageBuilder: (_, __) => tab(const MorePage())),
          GoRoute(path: Routes.profile, pageBuilder: (_, __) => tab(const ProfilePage())),
        ],
      ),
      GoRoute(path: '/employees/new', builder: (_, __) => const EmployeeFormPage()),
      GoRoute(path: '/employees/:id', builder: (_, s) => EmployeeDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/employees/:id/edit', builder: (_, s) => EmployeeFormPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/manage/:kind', builder: (_, s) => ManagePage(kind: s.pathParameters['kind']!)),
      GoRoute(path: '/schedules/new', builder: (_, __) => const ScheduleFormPage()),
      GoRoute(path: '/schedules/:id', builder: (_, s) => ScheduleDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/schedules/:id/edit', builder: (_, s) => ScheduleFormPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/tasks/new', builder: (_, __) => const TaskFormPage()),
      GoRoute(path: '/tasks/:id/edit', builder: (_, s) => TaskEditPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/tasks/:id', builder: (_, s) => TaskDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/attendance/corrections', builder: (_, __) => const CorrectionsPage()),
      GoRoute(path: '/attendance/corrections/:id', builder: (_, s) => CorrectionDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/attendance/:id', builder: (_, s) => AttendanceDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/attendance/:id/correct', builder: (_, s) => CorrectionFormPage(attendanceId: int.parse(s.pathParameters['id']!))),
      GoRoute(path: Routes.leave, builder: (_, __) => const LeavePage()),
      GoRoute(path: '/leave/new', builder: (_, __) => const LeaveFormPage()),
      GoRoute(path: '/leave/:id', builder: (_, s) => LeaveDetailPage(id: int.parse(s.pathParameters['id']!))),
      GoRoute(path: Routes.performance, builder: (_, __) => const PerformancePage()),
      GoRoute(path: '/performance/review', builder: (_, __) => const ReviewFormPage()),
      GoRoute(path: Routes.reports, builder: (_, __) => const ReportsPage()),
      GoRoute(path: '/reports/:type', builder: (_, s) => ReportDetailPage(type: s.pathParameters['type']!)),
      GoRoute(path: Routes.notifications, builder: (_, __) => const NotificationPage()),
      GoRoute(path: Routes.audit, builder: (_, __) => const AuditPage()),
      GoRoute(path: '/profile/edit', builder: (_, __) => const EditProfilePage()),
      GoRoute(path: '/profile/password', builder: (_, __) => const ChangePasswordPage()),
    ],
  );
});
