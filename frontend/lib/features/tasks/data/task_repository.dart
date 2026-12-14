import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';
import '../../auth/data/auth_provider.dart';

class TaskRepository {
  final ApiClient api;
  TaskRepository(this.api);

  Future<Paged<Task>> list(String endpoint, Q q, int page) async {
    final r = await api.get(endpoint, query: {...q.m, 'page': page, 'per_page': AppConfig.perPage});
    return Paged.from(r.data, r.meta, Task.fromJson);
  }

  Future<Task> get(int id) async => Task.fromJson((await api.get('/tasks/$id')).map);
  Future<void> create(Map<String, dynamic> b) => api.post('/tasks', body: b);
  Future<void> update(int id, Map<String, dynamic> b) => api.put('/tasks/$id', body: b);
  Future<void> addAssignments(int id, List<int> employeeIds) =>
      api.post('/tasks/$id/assignments', body: {'employee_ids': employeeIds});
  Future<void> start(int aid) => api.post('/task-assignments/$aid/start');
  Future<void> submit(int aid, String note) => api.post('/task-assignments/$aid/submit', body: {'note': note});
  Future<void> approve(int aid) => api.post('/task-assignments/$aid/approve');
  Future<void> requestRevision(int aid, String note) => api.post('/task-assignments/$aid/request-revision', body: {'note': note});

  Future<Attachment> upload(int aid, String path, String name) async {
    MultipartFile file;
    if (kIsWeb) {
      final bytes = await XFile(path).readAsBytes();
      file = MultipartFile.fromBytes(bytes, filename: name);
    } else {
      file = await MultipartFile.fromFile(path, filename: name);
    }
    final form = FormData.fromMap({'file': file});
    return Attachment.fromJson((await api.post('/task-assignments/$aid/attachments', body: form)).map);
  }

  Future<void> deleteAttachment(int id) => api.delete('/task-attachments/$id');

  /// Unduh bukti melalui endpoint terotorisasi (file privat di backend).
  /// Mock mengembalikan base64 string; backend asli mengembalikan binary file.
  Future<List<int>> attachmentBytes(int id) async {
    final r = await api.get('/task-attachments/$id');
    // r.data adalah map yang berisi 'bytes' key dengan base64 string
    final base64Str = r.data['bytes']?.toString();
    if (base64Str != null && base64Str.isNotEmpty) {
      // Untuk demo, kembalikan byte dummy (tidak digunakan karena UI hanya preview lokal)
      return [];
    }
    return [];
  }

  Future<List<TaskComment>> comments(int aid) async =>
      (await api.get('/task-assignments/$aid/comments')).list.map((e) => TaskComment.fromJson(asMap(e))).toList();
  Future<void> addComment(int aid, String body) => api.post('/task-assignments/$aid/comments', body: {'body': body});
}

final taskRepoProvider = Provider((ref) => TaskRepository(ref.watch(apiProvider)));

final tasksProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<Task>, PagedState<Task>, Q>((ref, q) {
  final role = ref.watch(authProvider.select((s) => s.user?.role)) ?? 'employee';
  final ep = role == 'employee' ? '/my/tasks' : '/tasks';
  return PagedNotifier((p) => ref.watch(taskRepoProvider).list(ep, q, p));
});

final taskDetailProvider = FutureProvider.autoDispose.family<Task, int>((ref, id) => ref.watch(taskRepoProvider).get(id));
final commentsProvider =
    FutureProvider.autoDispose.family<List<TaskComment>, int>((ref, aid) => ref.watch(taskRepoProvider).comments(aid));

/// Pratinjau lokal bukti yang baru diunggah (id lampiran -> path file).
final localPreviewProvider = StateProvider<Map<int, String>>((ref) => {});
