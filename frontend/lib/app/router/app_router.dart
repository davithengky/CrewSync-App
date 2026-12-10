import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../shared/widgets/module_placeholder_page.dart';
import 'role_shell.dart';
import 'route_access.dart';
import 'route_names.dart';
import 'route_paths.dart';
import 'unknown_route_page.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = RouterRefreshNotifier();
  ref.onDispose(refresh.dispose);
  ref.listen(authControllerProvider, (_, _) => refresh.refresh());

  final router = GoRouter(
    initialLocation: RoutePaths.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final isSplash = location == RoutePaths.splash;
      final isLogin = location == RoutePaths.login;
      final isForgotPassword = location == RoutePaths.forgotPassword;
      final isPublicAuthPage = isLogin || isForgotPassword;

      if (auth.status == AuthStatus.booting) {
        return isSplash ? null : RoutePaths.splash;
      }

      if (auth.status == AuthStatus.unauthenticated) {
        return isPublicAuthPage ? null : RoutePaths.login;
      }

      final role = auth.user?.role;
      if (role == null) return RoutePaths.login;

      if (isSplash || isPublicAuthPage) {
        return RoutePaths.dashboardFor(role);
      }

      final allowedRoles = RouteAccess.rolesFor(location);
      if (allowedRoles != null && !allowedRoles.contains(role)) {
        return RoutePaths.dashboardFor(role);
      }

      return null;
    },
    routes: [
      GoRoute(
        name: RouteNames.splash,
        path: RoutePaths.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        name: RouteNames.login,
        path: RoutePaths.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        name: RouteNames.forgotPassword,
        path: RoutePaths.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => RoleShell(child: child),
        routes: [
          GoRoute(
            name: RouteNames.ownerDashboard,
            path: RoutePaths.ownerDashboard,
            builder: (context, state) => const ModulePlaceholderPage(
              title: 'Dashboard Owner',
              description:
                  'Dashboard Owner akan diimplementasikan pada Sprint 2 '
                  'dengan ringkasan operasional perusahaan.',
              icon: Icons.dashboard_outlined,
              showSessionInfo: true,
              showLogout: true,
            ),
          ),
          GoRoute(
            name: RouteNames.hrDashboard,
            path: RoutePaths.hrDashboard,
            builder: (context, state) => const ModulePlaceholderPage(
              title: 'Dashboard HR',
              description:
                  'Dashboard HR akan diimplementasikan pada Sprint 2 dengan '
                  'ringkasan karyawan, jadwal, dan absensi.',
              icon: Icons.dashboard_outlined,
              showSessionInfo: true,
              showLogout: true,
            ),
          ),
          GoRoute(
            name: RouteNames.supervisorDashboard,
            path: RoutePaths.supervisorDashboard,
            builder: (context, state) => const ModulePlaceholderPage(
              title: 'Dashboard Supervisor',
              description:
                  'Dashboard Supervisor akan diimplementasikan pada Sprint 2 '
                  'dengan ringkasan tim, tugas, dan kehadiran.',
              icon: Icons.dashboard_outlined,
              showSessionInfo: true,
              showLogout: true,
            ),
          ),
          GoRoute(
            name: RouteNames.employeeDashboard,
            path: RoutePaths.employeeDashboard,
            builder: (context, state) => const ModulePlaceholderPage(
              title: 'Dashboard Karyawan',
              description:
                  'Dashboard Karyawan akan diimplementasikan pada Sprint 2 '
                  'dengan jadwal, absensi, dan tugas harian Anda.',
              icon: Icons.dashboard_outlined,
              showSessionInfo: true,
              showLogout: true,
            ),
          ),
          for (final module in _modules)
            GoRoute(
              name: module.name,
              path: module.path,
              builder: (context, state) => ModulePlaceholderPage(
                title: module.title,
                description: module.description,
                icon: module.icon,
                showLogout: module.showLogout,
              ),
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const UnknownRoutePage(),
  );

  ref.onDispose(router.dispose);
  return router;
});

class _ModuleRoute {
  const _ModuleRoute({
    required this.name,
    required this.path,
    required this.title,
    required this.description,
    required this.icon,
    this.showLogout = false,
  });

  final String name;
  final String path;
  final String title;
  final String description;
  final IconData icon;
  final bool showLogout;
}

const List<_ModuleRoute> _modules = [
  _ModuleRoute(
    name: RouteNames.employees,
    path: RoutePaths.employees,
    title: 'Karyawan',
    description:
        'Modul karyawan akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.people_alt_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.departments,
    path: RoutePaths.departments,
    title: 'Departemen',
    description:
        'Modul departemen akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.account_tree_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.positions,
    path: RoutePaths.positions,
    title: 'Jabatan',
    description: 'Modul jabatan akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.badge_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.workLocations,
    path: RoutePaths.workLocations,
    title: 'Lokasi Kerja',
    description:
        'Modul lokasi kerja dan geofence akan diimplementasikan pada sprint '
        'berikutnya.',
    icon: Icons.location_on_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.shifts,
    path: RoutePaths.shifts,
    title: 'Shift',
    description: 'Modul shift akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.schedule_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.schedules,
    path: RoutePaths.schedules,
    title: 'Jadwal',
    description:
        'Modul jadwal shift akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.calendar_month_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.attendance,
    path: RoutePaths.attendance,
    title: 'Absensi',
    description: 'Modul absensi akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.fact_check_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.tasks,
    path: RoutePaths.tasks,
    title: 'Tugas',
    description: 'Modul tugas akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.assignment_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.team,
    path: RoutePaths.team,
    title: 'Tim Saya',
    description:
        'Modul tim dan aktivitas anggota akan diimplementasikan pada sprint '
        'berikutnya.',
    icon: Icons.groups_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.leave,
    path: RoutePaths.leave,
    title: 'Izin & Cuti',
    description:
        'Modul izin dan cuti akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.event_busy_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.performance,
    path: RoutePaths.performance,
    title: 'Performa',
    description:
        'Modul performa akan diimplementasikan setelah rumus penilaian '
        'ditetapkan.',
    icon: Icons.trending_up_rounded,
  ),
  _ModuleRoute(
    name: RouteNames.reports,
    path: RoutePaths.reports,
    title: 'Laporan',
    description: 'Modul laporan akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.bar_chart_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.notifications,
    path: RoutePaths.notifications,
    title: 'Notifikasi',
    description:
        'Modul notifikasi akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.notifications_none_rounded,
  ),
  _ModuleRoute(
    name: RouteNames.users,
    path: RoutePaths.users,
    title: 'Pengguna',
    description:
        'Modul pengguna akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.manage_accounts_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.auditLogs,
    path: RoutePaths.auditLogs,
    title: 'Audit Log',
    description:
        'Modul audit log akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.history_rounded,
  ),
  _ModuleRoute(
    name: RouteNames.company,
    path: RoutePaths.company,
    title: 'Perusahaan',
    description:
        'Pengaturan perusahaan akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.business_outlined,
  ),
  _ModuleRoute(
    name: RouteNames.profile,
    path: RoutePaths.profile,
    title: 'Profil',
    description:
        'Halaman profil akan diimplementasikan pada sprint berikutnya.',
    icon: Icons.person_outline_rounded,
    showLogout: true,
  ),
  _ModuleRoute(
    name: RouteNames.more,
    path: RoutePaths.more,
    title: 'Menu Lainnya',
    description:
        'Menu tambahan sesuai role akan diimplementasikan pada sprint '
        'berikutnya.',
    icon: Icons.grid_view_outlined,
    showLogout: true,
  ),
];
