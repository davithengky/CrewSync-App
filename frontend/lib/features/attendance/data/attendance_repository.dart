import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/json.dart';
import '../../../core/utils/query.dart';
import '../../../shared/models/models.dart';
import '../../../shared/providers/paged.dart';

class AttendanceRepository {
  final ApiClient api;
  AttendanceRepository(this.api);

  Future<List<Schedule>> mySchedules(DateTime date) async {
    final r = await api.get('/my/schedules', query: {'date': Fmt.iso(date), 'per_page': 20});
    return r.list.map((e) => Schedule.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Map<String, dynamic> _body(int scheduleId, double lat, double lng, double acc) =>
      {'schedule_id': scheduleId, 'latitude': lat, 'longitude': lng, 'accuracy_m': acc};

  // Waktu absensi TIDAK dikirim dari client; server memakai waktunya sendiri.
  Future<Attendance> checkIn(int sid, double lat, double lng, double acc) async =>
      Attendance.fromJson((await api.post('/attendance/check-in', body: _body(sid, lat, lng, acc))).map);

  Future<Attendance> checkOut(int sid, double lat, double lng, double acc) async =>
      Attendance.fromJson((await api.post('/attendance/check-out', body: _body(sid, lat, lng, acc))).map);

  Future<Paged<Attendance>> history(Q q, int page) async {
    final r = await api.get('/attendance/me', query: {...q.m, 'page': page, 'per_page': AppConfig.perPage});
    return Paged.from(r.data, r.meta, Attendance.fromJson);
  }

  Future<Paged<Attendance>> monitor(Q q, int page) async {
    final r = await api.get('/attendance', query: {...q.m, 'page': page, 'per_page': AppConfig.perPage});
    return Paged.from(r.data, r.meta, Attendance.fromJson);
  }

  Future<Attendance> detail(int id) async => Attendance.fromJson((await api.get('/attendance/$id')).map);

  Future<List<AttendanceCorrection>> corrections(Q q) async {
    final r = await api.get('/attendance-corrections', query: {...q.m, 'per_page': 50});
    return r.list.map((e) => AttendanceCorrection.fromJson(asMap(e))).toList();
  }

  Future<AttendanceCorrection> correction(int id) async =>
      AttendanceCorrection.fromJson((await api.get('/attendance-corrections/$id')).map);

  Future<void> requestCorrection(int attendanceId, Map<String, dynamic> body) =>
      api.post('/attendance/$attendanceId/corrections', body: body);

  Future<void> approveCorrection(int id, String? note) =>
      api.post('/attendance-corrections/$id/approve', body: {'review_note': note ?? ''});

  Future<void> rejectCorrection(int id, String note) =>
      api.post('/attendance-corrections/$id/reject', body: {'review_note': note});
}

final attendanceRepoProvider = Provider((ref) => AttendanceRepository(ref.watch(apiProvider)));

final todaySchedulesProvider = FutureProvider.autoDispose<List<Schedule>>(
    (ref) => ref.watch(attendanceRepoProvider).mySchedules(DateTime.now()));

final historyProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<Attendance>, PagedState<Attendance>, Q>(
    (ref, q) => PagedNotifier((p) => ref.watch(attendanceRepoProvider).history(q, p)));

final monitorProvider = StateNotifierProvider.autoDispose.family<PagedNotifier<Attendance>, PagedState<Attendance>, Q>(
    (ref, q) => PagedNotifier((p) => ref.watch(attendanceRepoProvider).monitor(q, p)));

final attendanceDetailProvider =
    FutureProvider.autoDispose.family<Attendance, int>((ref, id) => ref.watch(attendanceRepoProvider).detail(id));

final correctionsProvider = FutureProvider.autoDispose
    .family<List<AttendanceCorrection>, Q>((ref, q) => ref.watch(attendanceRepoProvider).corrections(q));

final correctionDetailProvider = FutureProvider.autoDispose
    .family<AttendanceCorrection, int>((ref, id) => ref.watch(attendanceRepoProvider).correction(id));

final clockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

// ---- logika tampilan tombol (hanya petunjuk UI; validasi sebenarnya di backend) ----
enum AttPhase { none, early, canCheckIn, canCheckOut, done, ended }

class AttInfo {
  final AttPhase phase;
  final String message;
  const AttInfo(this.phase, this.message);
}

AttInfo attInfo(Schedule? s, DateTime now) {
  if (s == null) return const AttInfo(AttPhase.none, 'Tidak ada jadwal untuk hari ini.');
  if (s.status != 'published' && s.status != 'completed') {
    return const AttInfo(AttPhase.none, 'Jadwal belum dipublikasikan atau sudah dibatalkan.');
  }
  final a = s.attendance;
  if (a?.checkOutAt != null) return const AttInfo(AttPhase.done, 'Absensi hari ini sudah lengkap.');
  if (a?.checkInAt != null) return const AttInfo(AttPhase.canCheckOut, 'Anda sedang bekerja. Jangan lupa check-out.');
  if (now.isAfter(s.endAt)) {
    return const AttInfo(AttPhase.ended, 'Jadwal sudah berakhir. Hubungi HR jika perlu koreksi absensi.');
  }
  final open = s.startAt.subtract(const Duration(minutes: 60));
  if (now.isBefore(open)) return AttInfo(AttPhase.early, 'Check-in dibuka pukul ${Fmt.time(open)}.');
  return const AttInfo(AttPhase.canCheckIn, 'Anda dapat melakukan check-in sekarang.');
}

Schedule? pickSchedule(List<Schedule> l, DateTime now) {
  final ok = l.where((s) => s.status == 'published' || s.status == 'completed').toList();
  if (ok.isEmpty) return l.isEmpty ? null : l.first;
  for (final s in ok) {
    if (!now.isBefore(s.startAt.subtract(const Duration(minutes: 60))) && now.isBefore(s.endAt)) return s;
  }
  for (final s in ok) {
    if (s.startAt.isAfter(now)) return s;
  }
  return ok.last;
}
