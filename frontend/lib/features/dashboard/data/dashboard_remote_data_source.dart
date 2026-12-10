import '../../../../core/network/dio_client.dart';
import '../models/dashboard_models.dart';

abstract class DashboardRemoteDataSource {
  Future<OwnerDashboardData> getOwnerDashboard();
  Future<HrDashboardData> getHrDashboard();
  Future<SupervisorDashboardData> getSupervisorDashboard();
  Future<EmployeeDashboardData> getEmployeeDashboard();
}

class DashboardRemoteDataSourceImpl extends DashboardRemoteDataSource {
  final DioClient dio;

  DashboardRemoteDataSourceImpl(this.dio);

  @override
  Future<OwnerDashboardData> getOwnerDashboard() async {
    return dio.get(
      '/dashboard/owner',
      parser: (data) =>
          OwnerDashboardData.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<HrDashboardData> getHrDashboard() async {
    return dio.get(
      '/dashboard/hr',
      parser: (data) => HrDashboardData.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<SupervisorDashboardData> getSupervisorDashboard() async {
    return dio.get(
      '/dashboard/supervisor',
      parser: (data) =>
          SupervisorDashboardData.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<EmployeeDashboardData> getEmployeeDashboard() async {
    return dio.get(
      '/dashboard/employee',
      parser: (data) =>
          EmployeeDashboardData.fromJson(data as Map<String, dynamic>),
    );
  }
}
