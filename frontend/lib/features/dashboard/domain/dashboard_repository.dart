import '../models/dashboard_models.dart';

abstract class DashboardRepository {
  Future<OwnerDashboardData> getOwnerDashboard();
  Future<HrDashboardData> getHrDashboard();
  Future<SupervisorDashboardData> getSupervisorDashboard();
  Future<EmployeeDashboardData> getEmployeeDashboard();
}
