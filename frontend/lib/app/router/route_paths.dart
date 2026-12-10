import '../../shared/models/role.dart';

/// Route paths used by GoRouter.
abstract final class RoutePaths {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';

  static const String ownerDashboard = '/app/dashboard/owner';
  static const String hrDashboard = '/app/dashboard/hr';
  static const String supervisorDashboard = '/app/dashboard/supervisor';
  static const String employeeDashboard = '/app/dashboard/employee';

  static const String employees = '/app/employees';
  static const String departments = '/app/departments';
  static const String positions = '/app/positions';
  static const String workLocations = '/app/work-locations';
  static const String shifts = '/app/shifts';
  static const String schedules = '/app/schedules';
  static const String attendance = '/app/attendance';
  static const String tasks = '/app/tasks';
  static const String team = '/app/team';
  static const String leave = '/app/leave';
  static const String performance = '/app/performance';
  static const String reports = '/app/reports';
  static const String notifications = '/app/notifications';
  static const String users = '/app/users';
  static const String auditLogs = '/app/audit-logs';
  static const String company = '/app/company';
  static const String profile = '/app/profile';
  static const String more = '/app/more';

  /// Dashboard path for each role, used after login and for role redirects.
  static String dashboardFor(UserRole role) {
    return switch (role) {
      UserRole.owner => ownerDashboard,
      UserRole.hr => hrDashboard,
      UserRole.supervisor => supervisorDashboard,
      UserRole.employee => employeeDashboard,
    };
  }
}
