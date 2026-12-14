import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../../../app/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';

class LeaveRepository {
  final ApiClient api;
  LeaveRepository(this.api);

  Future<Paged<LeaveRequest>> list(Q q, int page) async {
    final r = await api.get('/leave-requests', query: {...q.m, 'page': page, 'per_page': AppConfig.perPage});
    return Paged.from(r.data, r.meta, LeaveRequest.fromJson);
  }

  Future<LeaveRequest> get(int id) async => LeaveRequest.fromJson((await api.get('/leave-requests/$id')).map);

  Future<void> create(Map<String, dynamic> fields, {String? filePath, String? fileName}) async {
    MultipartFile? attachment;
    if (filePath != null) {
      if (kIsWeb) {
        final bytes = await XFile(filePath).readAsBytes();
        attachment = MultipartFile.fromBytes(bytes, filename: fileName);
      } else {
        attachment = await MultipartFile.fromFile(filePath, filename: fileName);
      }
    }
    final form = FormData.fromMap({...fields, if (attachment != null) 'attachment': attachment});
    await api.post('/leave-requests', body: form);
  }

  Future<void> approve(int id, String? note) => api.post('/leave-requests/$id/approve', body: {'review_note': note ?? ''});
  Future<void> reject(int id, String note) => api.post('/leave-requests/$id/reject', body: {'review_note': note});
  Future<void> cancel(int id) => api.post('/leave-requests/$id/cancel');
}

final leaveRepoProvider = Provider((ref) => LeaveRepository(ref.watch(apiProvider)));

final leaveListProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<LeaveRequest>, PagedState<LeaveRequest>, Q>(
    (ref, q) => PagedNotifier((p) => ref.watch(leaveRepoProvider).list(q, p)));

final leaveDetailProvider =
    FutureProvider.autoDispose.family<LeaveRequest, int>((ref, id) => ref.watch(leaveRepoProvider).get(id));

final leaveTypesProvider = FutureProvider.autoDispose<List<LeaveType>>((ref) async =>
    (await ref.watch(apiProvider).get('/leave-types')).list.map((e) => LeaveType.fromJson(asMap(e))).toList());
