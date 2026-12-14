import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';

class NotificationRepository {
  final ApiClient api;
  NotificationRepository(this.api);

  Future<Paged<AppNotification>> list(int page) async {
    final r = await api.get('/notifications', query: {'page': page, 'per_page': 20});
    return Paged.from(r.data, r.meta, AppNotification.fromJson);
  }

  Future<int> unreadCount() async {
    final r = await api.get('/notifications', query: {'per_page': 1});
    return asInt(r.meta['unread_count']);
  }

  Future<void> read(int id) => api.post('/notifications/$id/read');
  Future<void> readAll() => api.post('/notifications/read-all');
}

final notificationRepoProvider = Provider((ref) => NotificationRepository(ref.watch(apiProvider)));

final unreadCountProvider = FutureProvider.autoDispose<int>((ref) => ref.watch(notificationRepoProvider).unreadCount());

final notificationsProvider = StateNotifierProvider.autoDispose<PagedNotifier<AppNotification>, PagedState<AppNotification>>(
    (ref) => PagedNotifier((p) => ref.watch(notificationRepoProvider).list(p)));
