import 'package:flutter/material.dart';

import '../../shared/models/role.dart';
import 'route_paths.dart';

class NavItem {
  const NavItem({
    required this.label,
    required this.path,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}

/// Bottom navigation per role, based on the UI/UX specification.
List<NavItem> bottomNavigationFor(UserRole role) {
  final dashboardPath = RoutePaths.dashboardFor(role);

  return switch (role) {
    UserRole.owner || UserRole.hr => [
      NavItem(
        label: 'Dashboard',
        path: dashboardPath,
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const NavItem(
        label: 'Karyawan',
        path: RoutePaths.employees,
        icon: Icons.people_alt_outlined,
        selectedIcon: Icons.people_alt_rounded,
      ),
      const NavItem(
        label: 'Jadwal',
        path: RoutePaths.schedules,
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
      ),
      const NavItem(
        label: 'Absensi',
        path: RoutePaths.attendance,
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
      ),
      const NavItem(
        label: 'Lainnya',
        path: RoutePaths.more,
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
    ],
    UserRole.supervisor => [
      NavItem(
        label: 'Dashboard',
        path: dashboardPath,
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      const NavItem(
        label: 'Tim',
        path: RoutePaths.team,
        icon: Icons.groups_outlined,
        selectedIcon: Icons.groups_rounded,
      ),
      const NavItem(
        label: 'Jadwal',
        path: RoutePaths.schedules,
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
      ),
      const NavItem(
        label: 'Tugas',
        path: RoutePaths.tasks,
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
      ),
      const NavItem(
        label: 'Lainnya',
        path: RoutePaths.more,
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
    ],
    UserRole.employee => [
      NavItem(
        label: 'Beranda',
        path: dashboardPath,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      const NavItem(
        label: 'Jadwal',
        path: RoutePaths.schedules,
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
      ),
      const NavItem(
        label: 'Absensi',
        path: RoutePaths.attendance,
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
      ),
      const NavItem(
        label: 'Tugas',
        path: RoutePaths.tasks,
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
      ),
      const NavItem(
        label: 'Profil',
        path: RoutePaths.profile,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ],
  };
}
