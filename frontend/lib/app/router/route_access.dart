import '../../shared/models/role.dart';
import 'route_paths.dart';

/// Role guard foundation for GoRouter.
///
/// The backend remains the source of truth; this guard only prevents the app
/// from opening a screen the role cannot use.
abstract final class RouteAccess {
  static const Set<UserRole> all = {
    UserRole.owner,
    UserRole.hr,
    UserRole.supervisor,
    UserRole.employee,
  };

  static const Set<UserRole> management = {UserRole.owner, UserRole.hr};
  static const Set<UserRole> operations = {
    UserRole.owner,
    UserRole.hr,
    UserRole.supervisor,
  };

  static const Map<String, Set<UserRole>> _rules = {
    RoutePaths.ownerDashboard: {UserRole.owner},
    RoutePaths.hrDashboard: {UserRole.hr},
    RoutePaths.supervisorDashboard: {UserRole.supervisor},
    RoutePaths.employeeDashboard: {UserRole.employee},
    RoutePaths.employees: management,
    RoutePaths.departments: management,
    RoutePaths.positions: management,
    RoutePaths.workLocations: management,
    RoutePaths.shifts: management,
    RoutePaths.schedules: all,
    RoutePaths.attendance: all,
    RoutePaths.tasks: all,
    RoutePaths.team: {UserRole.supervisor},
    RoutePaths.leave: all,
    RoutePaths.performance: all,
    RoutePaths.reports: operations,
    RoutePaths.notifications: all,
    RoutePaths.users: {UserRole.owner},
    RoutePaths.auditLogs: {UserRole.owner, UserRole.hr},
    RoutePaths.company: {UserRole.owner},
    RoutePaths.profile: all,
    RoutePaths.more: {UserRole.owner, UserRole.hr, UserRole.supervisor},
  };

  /// Returns the roles allowed for [location], including nested paths.
  static Set<UserRole>? rolesFor(String location) {
    final exact = _rules[location];
    if (exact != null) return exact;

    for (final entry in _rules.entries) {
      if (location.startsWith('${entry.key}/')) return entry.value;
    }
    return null;
  }
}
