import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/data/auth_provider.dart';

/// Seluruh angka dashboard dihitung backend dari data aktual sesuai scope role.
final dashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final role = ref.watch(authProvider.select((s) => s.user?.role)) ?? 'employee';
  return (await ref.watch(apiProvider).get('/dashboard/$role')).map;
});
