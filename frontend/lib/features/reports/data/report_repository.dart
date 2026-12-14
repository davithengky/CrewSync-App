import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';

/// Key: type + page + filter (dalam satu Q).
final reportProvider = FutureProvider.autoDispose.family<ReportData, Q>((ref, q) async {
  final type = q['type']!;
  final r = await ref.watch(apiProvider).get('/reports/$type', query: {...q.m}..remove('type'));
  return ReportData.from(r.map, r.meta);
});
