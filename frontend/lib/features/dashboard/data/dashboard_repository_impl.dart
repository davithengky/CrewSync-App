import '../../../../app/config/env.dart';
import '../data/dashboard_fixture_repository.dart';
import '../data/dashboard_remote_data_source.dart';
import '../domain/dashboard_repository.dart';
import '../models/dashboard_models.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource remoteDataSource;

  DashboardRepositoryImpl(this.remoteDataSource);

  @override
  Future<OwnerDashboardData> getOwnerDashboard() async {
    if (Env.useDevFixtures) {
      return DashboardFixtureRepository.getOwnerDashboard();
    }
    return remoteDataSource.getOwnerDashboard();
  }

  @override
  Future<HrDashboardData> getHrDashboard() async {
    if (Env.useDevFixtures) {
      return DashboardFixtureRepository.getHrDashboard();
    }
    return remoteDataSource.getHrDashboard();
  }

  @override
  Future<SupervisorDashboardData> getSupervisorDashboard() async {
    if (Env.useDevFixtures) {
      return DashboardFixtureRepository.getSupervisorDashboard();
    }
    return remoteDataSource.getSupervisorDashboard();
  }

  @override
  Future<EmployeeDashboardData> getEmployeeDashboard() async {
    if (Env.useDevFixtures) {
      return DashboardFixtureRepository.getEmployeeDashboard();
    }
    return remoteDataSource.getEmployeeDashboard();
  }
}
