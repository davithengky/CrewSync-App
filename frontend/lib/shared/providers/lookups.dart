import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/utils/json.dart';
import '../widgets/form_fields.dart';

/// Data dropdown dari API (departments, positions, work-locations, shifts, employees).
/// Hanya record aktif yang diambil agar tidak bisa dipakai untuk data baru.
final lookupProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, path) async {
  final r = await ref.watch(apiProvider).get(path, query: {'per_page': 100, 'active': 1});
  return r.list.map((e) => asMap(e)).toList();
});

List<Opt<int>> toOpts(List<Map<String, dynamic>>? l, {String Function(Map<String, dynamic>)? sub}) =>
    (l ?? [])
        .map((e) => Opt<int>(asInt(e['id']), asStr(e['name']), sub?.call(e)))
        .toList();
