import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../auth/data/auth_provider.dart';

class ScheduleRepository {
  final ApiClient api;
  ScheduleRepository(this.api);

  Future<List<Schedule>> range(String endpoint, Q q) async {
    final r = await api.get(endpoint, query: {...q.m, 'per_page': 200});
    return r.list.map((e) => Schedule.fromJson(asMap(e))).toList();
  }

  Future<Schedule> get(int id) async => Schedule.fromJson((await api.get('/schedules/$id')).map);
  Future<Schedule> create(Map<String, dynamic> b) async => Schedule.fromJson((await api.post('/schedules', body: b)).map);
  Future<Schedule> update(int id, Map<String, dynamic> b) async => Schedule.fromJson((await api.put('/schedules/$id', body: b)).map);
  Future<void> publish(int id) => api.post('/schedules/$id/publish');
  Future<void> cancel(int id, String reason) => api.post('/schedules/$id/cancel', body: {'reason': reason});
  Future<void> delete(int id) => api.delete('/schedules/$id');
}

final scheduleRepoProvider = Provider((ref) => ScheduleRepository(ref.watch(apiProvider)));

/// Endpoint mengikuti role: owner/hr -> /schedules, supervisor -> /team/schedules, employee -> /my/schedules.
final schedulesRangeProvider = FutureProvider.autoDispose.family<List<Schedule>, Q>((ref, q) {
  final role = ref.watch(authProvider.select((s) => s.user?.role)) ?? 'employee';
  final ep = role == 'employee' ? '/my/schedules' : (role == 'supervisor' ? '/team/schedules' : '/schedules');
  return ref.watch(scheduleRepoProvider).range(ep, q);
});

final scheduleDetailProvider =
    FutureProvider.autoDispose.family<Schedule, int>((ref, id) => ref.watch(scheduleRepoProvider).get(id));
