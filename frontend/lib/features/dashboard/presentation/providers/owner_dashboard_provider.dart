import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/config/env.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/dashboard_fixture_repository.dart';
import '../../data/dashboard_remote_data_source.dart';
import '../../data/dashboard_repository_impl.dart';
import '../../domain/dashboard_repository.dart';
import '../../models/owner_dashboard.dart';
import '../../models/hr_dashboard.dart';
import '../../models/supervisor_dashboard.dart';
import '../../models/employee_dashboard.dart';

// Remote data source provider
final dashboardRemoteDataSourceProvider = Provider<DashboardRemoteDataSource>((
  ref,
) {
  return DashboardRemoteDataSourceImpl(ref.watch(dioClientProvider));
});

// Repository provider
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(ref.watch(dashboardRemoteDataSourceProvider));
});

// Owner dashboard provider
final ownerDashboardProvider = FutureProvider.autoDispose<OwnerDashboardData>((
  ref,
) async {
  final repository = ref.watch(dashboardRepositoryProvider);

  if (Env.useDevFixtures) {
    await Future.delayed(const Duration(milliseconds: 500)); // Simulasi delay
    return DashboardFixtureRepository.getOwnerDashboard();
  }

  return repository.getOwnerDashboard();
});

// HR dashboard provider
final hrDashboardProvider = FutureProvider.autoDispose<HrDashboardData>((
  ref,
) async {
  final repository = ref.watch(dashboardRepositoryProvider);

  if (Env.useDevFixtures) {
    await Future.delayed(const Duration(milliseconds: 500));
    return DashboardFixtureRepository.getHrDashboard();
  }

  return repository.getHrDashboard();
});

// Supervisor dashboard provider
final supervisorDashboardProvider =
    FutureProvider.autoDispose<SupervisorDashboardData>((ref) async {
      final repository = ref.watch(dashboardRepositoryProvider);

      if (Env.useDevFixtures) {
        await Future.delayed(const Duration(milliseconds: 500));
        return DashboardFixtureRepository.getSupervisorDashboard();
      }

      return repository.getSupervisorDashboard();
    });

// Employee dashboard provider
final employeeDashboardProvider =
    FutureProvider.autoDispose<EmployeeDashboardData>((ref) async {
      final repository = ref.watch(dashboardRepositoryProvider);

      if (Env.useDevFixtures) {
        await Future.delayed(const Duration(milliseconds: 500));
        return DashboardFixtureRepository.getEmployeeDashboard();
      }

      return repository.getEmployeeDashboard();
    });
