/// Centralized API paths. Never hardcode endpoint paths in features.
abstract final class ApiEndpoints {
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String profile = '/profile';
  static const String changePassword = '/profile/password';

  static const String employees = '/employees';
  static const String departments = '/departments';
  static const String positions = '/positions';
  static const String workLocations = '/work-locations';
  static const String shifts = '/shifts';
  static const String schedules = '/schedules';
  static const String mySchedules = '/my/schedules';
  static const String teamSchedules = '/team/schedules';

  static const String checkIn = '/attendance/check-in';
  static const String checkOut = '/attendance/check-out';
  static const String attendance = '/attendance';
  static const String myAttendance = '/attendance/me';

  static const String tasks = '/tasks';
  static const String myTasks = '/my/tasks';
  static const String assignments = '/task-assignments';

  static const String leaveTypes = '/leave-types';
  static const String leaveRequests = '/leave-requests';

  static const String dashboards = '/dashboard';
  static const String reports = '/reports';
  static const String notifications = '/notifications';
  static const String auditLogs = '/audit-logs';
  static const String company = '/company';

  static String byId(String base, Object id) => '$base/$id';

  static String employee(Object id) => byId(employees, id);
  static String department(Object id) => byId(departments, id);
  static String position(Object id) => byId(positions, id);
  static String workLocation(Object id) => byId(workLocations, id);
  static String shift(Object id) => byId(shifts, id);
  static String schedule(Object id) => byId(schedules, id);
  static String task(Object id) => byId(tasks, id);
  static String leaveRequest(Object id) => byId(leaveRequests, id);
  static String assignment(Object id) => byId(assignments, id);
}
