import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';

class EmployeeRepository {
  final ApiClient api;
  EmployeeRepository(this.api);

  Future<Paged<Employee>> list(Q q, int page) async {
    final r = await api.get('/employees', query: {...q.m, 'page': page, 'per_page': AppConfig.perPage});
    return Paged.from(r.data, r.meta, Employee.fromJson);
  }

  Future<Employee> get(int id) async => Employee.fromJson((await api.get('/employees/$id')).map);
  Future<Employee> create(Map<String, dynamic> b) async => Employee.fromJson((await api.post('/employees', body: b)).map);
  Future<Employee> update(int id, Map<String, dynamic> b) async => Employee.fromJson((await api.put('/employees/$id', body: b)).map);
  Future<void> deactivate(int id) => api.post('/employees/$id/deactivate');
}

final employeeRepoProvider = Provider((ref) => EmployeeRepository(ref.watch(apiProvider)));

final employeesProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<Employee>, PagedState<Employee>, Q>(
    (ref, q) => PagedNotifier((p) => ref.watch(employeeRepoProvider).list(q, p)));

final employeeDetailProvider =
    FutureProvider.autoDispose.family<Employee, int>((ref, id) => ref.watch(employeeRepoProvider).get(id));
