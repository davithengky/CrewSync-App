import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';

class PerformanceRepository {
  final ApiClient api;
  PerformanceRepository(this.api);

  Future<Paged<Review>> reviews(int page) async {
    final r = await api.get('/performance/reviews', query: {'page': page, 'per_page': 10});
    return Paged.from(r.data, r.meta, Review.fromJson);
  }

  Future<List<Criteria>> criteria() async =>
      (await api.get('/performance/criteria')).list.map((e) => Criteria.fromJson(asMap(e))).toList();

  Future<void> create(Map<String, dynamic> b) => api.post('/performance/reviews', body: b);
}

final performanceRepoProvider = Provider((ref) => PerformanceRepository(ref.watch(apiProvider)));

final reviewsProvider = StateNotifierProvider.autoDispose<PagedNotifier<Review>, PagedState<Review>>(
    (ref) => PagedNotifier((p) => ref.watch(performanceRepoProvider).reviews(p)));

final criteriaProvider = FutureProvider.autoDispose<List<Criteria>>((ref) => ref.watch(performanceRepoProvider).criteria());
