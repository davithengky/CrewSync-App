import 'package:crewsync/core/network/mock/mock_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('login demo dan endpoint terproteksi berjalan', () {
    final login = MockServer.instance.handle('POST', '/auth/login', {}, {
      'email': 'owner@crewsync.id',
      'password': 'password123',
    }, null);
    final token = (login.data as Map)['token'] as String;
    expect(token, startsWith('mock-token-'));

    final me = MockServer.instance.handle('GET', '/auth/me', {}, null, token);
    expect((me.data as Map)['email'], 'owner@crewsync.id');

    final dashboard = MockServer.instance.handle('GET', '/dashboard/owner', {}, null, token);
    expect(dashboard.status, 200);
  });

  test('alur koreksi absensi: karyawan mengajukan, HR menyetujui', () {
    String token(String email) =>
        (MockServer.instance.handle('POST', '/auth/login', {}, {'email': email, 'password': 'password123'}, null).data
            as Map)['token'] as String;

    final employee = token('employee@crewsync.id');
    final list = MockServer.instance.handle('GET', '/attendance-corrections', {'mine': '1'}, null, employee);
    expect((list.data as List), isNotEmpty);
    final first = (list.data as List).first as Map;
    expect(first['status'], 'pending');

    final hr = token('hr@crewsync.id');
    final approve = MockServer.instance.handle(
        'POST', '/attendance-corrections/${first['id']}/approve', {}, {'review_note': 'Data sudah dicek'}, hr);
    expect(approve.status, 200);
    expect((approve.data as Map)['status'], 'approved');

    final attId = (approve.data as Map)['attendance_id'];
    final att = MockServer.instance.handle('GET', '/attendance/$attId', {}, null, hr);
    expect((att.data as Map)['status'], 'corrected');
  });

  test('hapus master data yang masih dipakai ditolak dengan jelas', () {
    final owner = (MockServer.instance.handle('POST', '/auth/login', {},
        {'email': 'owner@crewsync.id', 'password': 'password123'}, null).data as Map)['token'] as String;

    expect(
      () => MockServer.instance.handle('DELETE', '/departments/1', {}, null, owner),
      throwsA(isA<MockFail>()),
    );
  });

  test('supervisor dapat membuat, mengubah, dan menambah penerima tugas', () {
    final sup = (MockServer.instance.handle('POST', '/auth/login', {},
        {'email': 'supervisor@crewsync.id', 'password': 'password123'}, null).data as Map)['token'] as String;

    final created = MockServer.instance.handle('POST', '/tasks', {}, {
      'title': 'Tugas uji CRUD',
      'description': 'Dibuat oleh pengujian',
      'priority': 'high',
      'employee_ids': [5],
    }, sup);
    expect(created.status, 201);
    final id = (created.data as Map)['id'];

    final updated = MockServer.instance.handle('PUT', '/tasks/$id', {}, {
      'title': 'Tugas uji CRUD (edit)',
      'description': 'Sudah diubah',
      'priority': 'medium',
    }, sup);
    expect(updated.status, 200);
    expect((updated.data as Map)['title'], 'Tugas uji CRUD (edit)');

    final assigned = MockServer.instance.handle('POST', '/tasks/$id/assignments', {}, {
      'employee_ids': [6],
    }, sup);
    expect(assigned.status, 201);
    expect(((assigned.data as Map)['assignments'] as List).length, 2);
  });

  test('karyawan dapat mengajukan koreksi pada absensi miliknya', () {
    final emp = (MockServer.instance.handle('POST', '/auth/login', {},
        {'email': 'employee@crewsync.id', 'password': 'password123'}, null).data as Map)['token'] as String;

    final hist = MockServer.instance.handle('GET', '/attendance/me', {'per_page': '50'}, null, emp);
    final att = (hist.data as List)
        .cast<Map>()
        .firstWhere((a) => a['check_out_at'] != null && a['status'] != 'corrected');

    final res = MockServer.instance.handle('POST', '/attendance/${att['id']}/corrections', {}, {
      'reason': 'Uji pengajuan koreksi',
      'requested_check_out_at': DateTime.now().toIso8601String(),
    }, emp);
    expect(res.status, 201);
    expect((res.data as Map)['status'], 'pending');
  });
}
