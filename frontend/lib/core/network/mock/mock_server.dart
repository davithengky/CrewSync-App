// MockServer: meniru backend Laravel REST API (/api/v1) secara in-memory untuk mode demo.
// Aturan bisnis (overlap jadwal, geofence Haversine, state transition, scope RBAC)
// dijalankan di sini seperti di backend sungguhan. Aktifkan backend asli dengan
// --dart-define=USE_MOCK_API=false.
library mock_server;

import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../utils/json.dart';

part 'mock_seed.dart';
part 'mock_routes_a.dart';
part 'mock_routes_b.dart';

typedef _M = Map<String, dynamic>;

class MockFail implements Exception {
  final int status;
  final String message;
  final Map<String, List<String>>? errors;
  final String? code;
  MockFail(this.status, this.message, {this.errors, this.code});
  Map<String, dynamic> toJson() => {
        'success': false,
        'message': message,
        if (errors != null) 'errors': errors,
        if (code != null) 'code': code,
      };
}

class MockOut {
  final dynamic data;
  final Map<String, dynamic> meta;
  final String message;
  final int status;
  MockOut(this.data, {this.meta = const {}, this.message = 'Data berhasil diambil', this.status = 200});
  Map<String, dynamic> toJson() => {'success': true, 'message': message, 'data': data, 'meta': meta};
}

class MockApiInterceptor extends Interceptor {
  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    await Future.delayed(const Duration(milliseconds: 260));
    final auth = options.headers['Authorization']?.toString();
    final token = auth?.replaceFirst('Bearer ', '');
    try {
      final out = MockServer.instance.handle(
          options.method, options.path, options.queryParameters, options.data, token);
      handler.resolve(Response(requestOptions: options, statusCode: out.status, data: out.toJson()));
    } on MockFail catch (e) {
      handler.reject(DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: options, statusCode: e.status, data: e.toJson()),
      ));
    }
  }
}

class _Ctx {
  final Map<String, String> q;
  final _M body;
  final Map<String, MultipartFile> files;
  final List<String> g;
  final _M? user;
  _Ctx(this.q, this.body, this.files, this.g, this.user);
  _M get u => user!;
  String get role => u['role'] as String;
  int? qi(String k) => _i(q[k]);
}

class _Route {
  final String method;
  final RegExp re;
  final MockOut Function(_Ctx) h;
  final bool auth;
  _Route(this.method, this.re, this.h, this.auth);
}

// ---------- helper murni ----------
String _p2(int n) => n.toString().padLeft(2, '0');
String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_p2(d.month)}-${_p2(d.day)}';
dynamic _t(dynamic v) => v is DateTime ? v.toIso8601String() : null;
int? _i(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v'));
DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
String _hm(DateTime d) => '${_p2(d.hour)}:${_p2(d.minute)}';
String _dmy(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String _cap(String s) =>
    s.split('_').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');

double _hav(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

DateTime? _parseDate(dynamic v) => v == null ? null : DateTime.tryParse('$v');

class MockServer {
  static final MockServer instance = MockServer._();
  MockServer._() {
    seed();
    registerA();
    registerB();
  }

  int _seq = 2000;
  int nid() => ++_seq;

  final List<_M> users = [], departments = [], positions = [], locations = [], shifts = [];
  final List<_M> schedules = [], histories = [], attendance = [], corrections = [];
  final List<_M> tasks = [], assignments = [], attachments = [], comments = [];
  final List<_M> leaveTypes = [], leaves = [], notifications = [], audits = [], criteria = [], reviews = [];
  final List<_Route> _table = [];

  void on(String method, String pattern, MockOut Function(_Ctx c) h, {bool auth = true}) =>
      _table.add(_Route(method, RegExp('^$pattern\$'), h, auth));

  MockOut handle(String method, String rawPath, Map<String, dynamic> query, dynamic data, String? token) {
    final path = rawPath.split('?').first;
    for (final r in _table) {
      if (r.method != method) continue;
      final m = r.re.firstMatch(path);
      if (m == null) continue;
      _M? user;
      if (r.auth) {
        user = _userFromToken(token);
        if (user == null) throw MockFail(401, 'Sesi Anda berakhir. Silakan login kembali.');
      }
      final body = <String, dynamic>{};
      final files = <String, MultipartFile>{};
      if (data is FormData) {
        for (final f in data.fields) {
          body[f.key] = f.value;
        }
        for (final f in data.files) {
          files[f.key] = f.value;
        }
      } else if (data is Map) {
        body.addAll(Map<String, dynamic>.from(data));
      }
      final g = [for (var i = 1; i <= m.groupCount; i++) m.group(i) ?? ''];
      final q = query.map((k, v) => MapEntry(k, '$v'));
      return r.h(_Ctx(q, body, files, g, user));
    }
    throw MockFail(404, 'Endpoint tidak ditemukan: $method $path');
  }

  _M? _userFromToken(String? token) {
    if (token == null || !token.startsWith('mock-token-')) return null;
    final id = int.tryParse(token.substring(11));
    final u = users.where((x) => x['id'] == id).firstOrNull;
    return (u != null && u['is_active'] == true) ? u : null;
  }

  // ---------- util ----------
  _M byId(List<_M> l, dynamic id) {
    final n = _i(id);
    return l.firstWhere((e) => e['id'] == n, orElse: () => <String, dynamic>{});
  }

  void need(_Ctx c, List<String> roles) {
    if (!roles.contains(c.role)) throw MockFail(403, 'Anda tidak memiliki akses ke fitur ini.');
  }

  Never forbidden() => throw MockFail(403, 'Anda tidak berhak mengakses data ini.');
  Never notFound([String what = 'Data']) => throw MockFail(404, '$what tidak ditemukan.');
  Never invalid(Map<String, List<String>> errs) => throw MockFail(422, 'Data tidak valid', errors: errs);

  Set<int> scope(_M u) {
    final role = u['role'];
    if (role == 'owner' || role == 'hr') return users.map((e) => e['id'] as int).toSet();
    if (role == 'supervisor') {
      return users.where((e) => e['supervisor_id'] == u['id']).map((e) => e['id'] as int).toSet();
    }
    return {u['id'] as int};
  }

  MockOut paged(List<_M> items, _Ctx c, dynamic Function(_M) map,
      {int per = 15, Map<String, dynamic> extra = const {}}) {
    final p = math.max(1, c.qi('page') ?? 1);
    final pp = math.max(1, c.qi('per_page') ?? per);
    final last = math.max(1, (items.length / pp).ceil());
    final slice = items.skip((p - 1) * pp).take(pp).map(map).toList();
    return MockOut(slice, meta: {'page': p, 'per_page': pp, 'total': items.length, 'last_page': last, ...extra});
  }

  void notify(dynamic userId, String type, String title, String body, String route) {
    notifications.add({
      'id': nid(), 'user_id': userId, 'type': type, 'title': title, 'body': body,
      'route': route, 'read_at': null, 'created_at': DateTime.now(),
    });
  }

  void audit(_M actor, String action, String subjectType, dynamic id) {
    audits.add({
      'id': nid(), 'actor_id': actor['id'], 'action': action, 'subject_type': subjectType,
      'subject_id': id, 'ip_address': '10.0.2.16', 'created_at': DateTime.now(),
    });
  }

  // ---------- hydrator ----------
  _M? refOf(_M m) => m.isEmpty ? null : {'id': m['id'], 'name': m['name']};
  _M empRef(_M e) => {'id': e['id'], 'name': e['name'], 'employee_code': e['code']};

  _M locJson(_M l) => l.isEmpty
      ? <String, dynamic>{}
      : {
          'id': l['id'], 'name': l['name'], 'address': l['address'], 'latitude': l['latitude'],
          'longitude': l['longitude'], 'attendance_radius_m': l['attendance_radius_m'],
          'is_active': l['is_active'],
        };

  _M empJson(_M e) {
    final sup = byId(users, e['supervisor_id']);
    return {
      'id': e['id'], 'user_id': e['id'], 'employee_code': e['code'], 'name': e['name'],
      'email': e['email'], 'phone': e['phone'], 'role': e['role'], 'is_active': e['is_active'],
      'employment_status': e['is_active'] == true ? 'active' : 'inactive',
      'join_date': _iso(e['join_date'] as DateTime),
      'department': refOf(byId(departments, e['department_id'])),
      'position': refOf(byId(positions, e['position_id'])),
      'work_location': refOf(byId(locations, e['location_id'])),
      'supervisor': sup.isEmpty ? null : refOf(sup),
      'permissions': e['permissions'],
    };
  }

  String attStatus(_M a, _M s) {
    final st = a['status'] as String;
    if (a['check_in_at'] != null && a['check_out_at'] == null && st != 'corrected' &&
        DateTime.now().isAfter(s['end_at'] as DateTime)) {
      return 'incomplete';
    }
    return st;
  }

  _M attBrief(_M a, _M s) => {
        'id': a['id'], 'schedule_id': a['schedule_id'], 'status': attStatus(a, s),
        'check_in_at': _t(a['check_in_at']), 'check_out_at': _t(a['check_out_at']),
        'check_in_distance_m': a['check_in_distance_m'],
        'check_in_accuracy_m': a['check_in_accuracy_m'], 'check_out_accuracy_m': a['check_out_accuracy_m'],
        'notes': a['notes'],
      };

  _M schedJson(_M s, {bool detail = false, bool withAtt = true}) {
    final e = byId(users, s['employee_id']);
    final sh = byId(shifts, s['shift_id']);
    final att = attendance.where((a) => a['schedule_id'] == s['id']).firstOrNull;
    return {
      'id': s['id'],
      'employee': empRef(e),
      'shift': {'id': sh['id'], 'name': sh['name'], 'grace_period_minutes': sh['grace_period_minutes']},
      'work_location': locJson(byId(locations, s['location_id'])),
      'work_date': _iso(s['work_date'] as DateTime),
      'start_at': _t(s['start_at']),
      'end_at': _t(s['end_at']),
      'status': s['status'],
      'published_at': _t(s['published_at']),
      'created_by': refOf(byId(users, s['created_by'])),
      'notes': s['notes'],
      if (withAtt) 'attendance': att == null ? null : attBrief(att, s),
      if (detail)
        'history': histories
            .where((h) => h['schedule_id'] == s['id'])
            .toList()
            .reversed
            .map((h) => {
                  'action': h['action'],
                  'changed_by': refOf(byId(users, h['changed_by'])),
                  'reason': h['reason'],
                  'created_at': _t(h['created_at']),
                })
            .toList(),
    };
  }

  void hist(_M s, _M user, String action, {String? reason}) {
    histories.add({
      'id': nid(), 'schedule_id': s['id'], 'changed_by': user['id'], 'action': action,
      'reason': reason, 'created_at': DateTime.now(),
    });
  }

  _M attRow(_M s) {
    final a = attendance.where((x) => x['schedule_id'] == s['id']).firstOrNull;
    final e = byId(users, s['employee_id']);
    final sh = byId(shifts, s['shift_id']);
    String status;
    if (a != null) {
      status = attStatus(a, s);
    } else {
      final grace = (sh['grace_period_minutes'] as int?) ?? 0;
      status = DateTime.now().isAfter((s['start_at'] as DateTime).add(Duration(minutes: grace)))
          ? 'absent'
          : 'not_started';
    }
    return {
      'id': a?['id'], 'schedule_id': s['id'], 'employee': empRef(e),
      'department': refOf(byId(departments, e['department_id'])),
      'schedule': schedJson(s, withAtt: false),
      'check_in_at': _t(a?['check_in_at']), 'check_out_at': _t(a?['check_out_at']),
      'status': status, 'check_in_distance_m': a?['check_in_distance_m'],
      'check_in_accuracy_m': a?['check_in_accuracy_m'], 'check_out_accuracy_m': a?['check_out_accuracy_m'],
      'notes': a?['notes'],
    };
  }

  List<_M> rowsForDay(DateTime day, Set<int> sc) => schedules
      .where((s) =>
          sc.contains(s['employee_id']) &&
          (s['status'] == 'published' || s['status'] == 'completed') &&
          DateUtils0.same(s['work_date'] as DateTime, day))
      .map(attRow)
      .toList();

  Map<String, int> stats(List<_M> rows) {
    int n(List<String> k) => rows.where((r) => k.contains(r['status'])).length;
    return {
      'present': n(['present', 'corrected']), 'late': n(['late']),
      'absent': n(['absent']), 'incomplete': n(['incomplete']),
    };
  }

  String aggStatus(List<_M> a) {
    if (a.isEmpty) return 'todo';
    if (a.any((x) => x['status'] == 'submitted')) return 'submitted';
    if (a.every((x) => x['status'] == 'approved')) return 'approved';
    if (a.any((x) => x['status'] == 'in_progress' || x['status'] == 'revision_requested')) return 'in_progress';
    return 'todo';
  }

  double reviewTotal(Map<int, double> scores) {
    double sw = 0, sum = 0;
    for (final c in criteria) {
      sw += (c['weight'] as num).toDouble();
      sum += (scores[c['id']] ?? 0) * (c['weight'] as num).toDouble();
    }
    return sw == 0 ? 0 : double.parse((sum / sw).toStringAsFixed(2));
  }
}

class DateUtils0 {
  static bool same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
