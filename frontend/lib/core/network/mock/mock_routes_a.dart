part of 'mock_server.dart';

extension MockRoutesA on MockServer {
  _M meJson(_M u) => {...empJson(u), 'employee_id': u['id']};

  void registerA() {
    // ================= AUTH =================
    on('POST', '/auth/login', (c) {
      final email = asStr(c.body['email']).trim().toLowerCase();
      final pw = asStr(c.body['password']);
      final errs = <String, List<String>>{};
      if (email.isEmpty) errs['email'] = ['Email wajib diisi.'];
      if (pw.isEmpty) errs['password'] = ['Password wajib diisi.'];
      if (errs.isNotEmpty) invalid(errs);
      final u = users.where((x) => x['email'] == email).firstOrNull;
      if (u == null || u['password'] != pw) throw MockFail(401, 'Email atau password salah.');
      if (u['is_active'] != true) throw MockFail(403, 'Akun Anda dinonaktifkan. Hubungi HR atau Owner.');
      audit(u, 'auth.login', 'user', u['id']);
      return MockOut({'token': 'mock-token-${u['id']}', 'user': meJson(u)}, message: 'Login berhasil');
    }, auth: false);

    on('POST', '/auth/logout', (c) => MockOut(null, message: 'Logout berhasil'));
    on('GET', '/auth/me', (c) => MockOut(meJson(c.u)));
    on('POST', '/auth/forgot-password', (c) {
      final e = asStr(c.body['email']);
      if (V0.email(e) != null) invalid({'email': ['Format email tidak valid.']});
      return MockOut(null, message: 'Jika email terdaftar, tautan reset password telah dikirim.');
    }, auth: false);
    on('POST', '/auth/reset-password', (c) => MockOut(null, message: 'Password berhasil diatur ulang.'), auth: false);

    on('PUT', '/profile', (c) {
      final name = asStr(c.body['name']).trim();
      if (name.isEmpty) invalid({'name': ['Nama wajib diisi.']});
      c.u['name'] = name;
      c.u['phone'] = asStr(c.body['phone']).trim();
      return MockOut(meJson(c.u), message: 'Profil berhasil diperbarui');
    });
    on('PUT', '/profile/password', (c) {
      final errs = <String, List<String>>{};
      if (c.u['password'] != asStr(c.body['current_password'])) errs['current_password'] = ['Password saat ini salah.'];
      final np = asStr(c.body['password']);
      if (np.length < 8) errs['password'] = ['Password baru minimal 8 karakter.'];
      if (np != asStr(c.body['password_confirmation'])) errs['password_confirmation'] = ['Konfirmasi password tidak cocok.'];
      if (errs.isNotEmpty) invalid(errs);
      c.u['password'] = np;
      return MockOut(null, message: 'Password berhasil diubah');
    });

    // ================= EMPLOYEES =================
    on('GET', '/employees', (c) {
      need(c, ['owner', 'hr', 'supervisor']);
      final sc = scope(c.u);
      var l = users.where((e) => sc.contains(e['id'])).toList();
      final s = (c.q['search'] ?? '').toLowerCase();
      if (s.isNotEmpty) l = l.where((e) => '${e['name']} ${e['code']} ${e['email']}'.toLowerCase().contains(s)).toList();
      final d = c.qi('department_id');
      if (d != null) l = l.where((e) => e['department_id'] == d).toList();
      final p = c.qi('position_id');
      if (p != null) l = l.where((e) => e['position_id'] == p).toList();
      if (c.q['status'] == 'active' || c.q['active'] == '1') l = l.where((e) => e['is_active'] == true).toList();
      if (c.q['status'] == 'inactive') l = l.where((e) => e['is_active'] != true).toList();
      l.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
      return paged(l, c, empJson);
    });

    on('GET', r'/employees/(\d+)', (c) {
      final e = byId(users, c.g[0]);
      if (e.isEmpty) notFound('Karyawan');
      if (!scope(c.u).contains(e['id'])) forbidden();
      return MockOut(empJson(e));
    });

    Map<String, List<String>> vEmp(_Ctx c, int? selfId) {
      final b = c.body, errs = <String, List<String>>{};
      if (asStr(b['name']).trim().isEmpty) errs['name'] = ['Nama lengkap wajib diisi.'];
      final em = asStr(b['email']).trim().toLowerCase();
      if (V0.email(em) != null) {
        errs['email'] = ['Format email tidak valid.'];
      } else if (users.any((x) => x['email'] == em && x['id'] != selfId)) {
        errs['email'] = ['Email sudah digunakan.'];
      }
      final code = asStr(b['employee_code']).trim();
      if (code.isEmpty) {
        errs['employee_code'] = ['Employee code wajib diisi.'];
      } else if (users.any((x) => (x['code'] as String).toLowerCase() == code.toLowerCase() && x['id'] != selfId)) {
        errs['employee_code'] = ['Employee code sudah digunakan.'];
      }
      if (byId(departments, b['department_id']).isEmpty) errs['department_id'] = ['Departemen wajib dipilih.'];
      if (byId(positions, b['position_id']).isEmpty) errs['position_id'] = ['Jabatan wajib dipilih.'];
      if (byId(locations, b['work_location_id']).isEmpty) errs['work_location_id'] = ['Lokasi kerja wajib dipilih.'];
      if (_parseDate(b['join_date']) == null) errs['join_date'] = ['Tanggal bergabung wajib diisi.'];
      final role = asStr(b['role'], 'employee');
      final allowed = c.role == 'owner' ? ['hr', 'supervisor', 'employee', 'owner'] : ['supervisor', 'employee'];
      if (!allowed.contains(role)) errs['role'] = ['Anda tidak dapat menetapkan role ini.'];
      return errs;
    }

    MockOut saveEmp(_Ctx c, _M target) {
      final b = c.body;
      target['name'] = asStr(b['name']).trim();
      target['email'] = asStr(b['email']).trim().toLowerCase();
      target['phone'] = asStr(b['phone']).trim();
      target['code'] = asStr(b['employee_code']).trim();
      target['department_id'] = _i(b['department_id']);
      target['position_id'] = _i(b['position_id']);
      target['location_id'] = _i(b['work_location_id']);
      target['supervisor_id'] = _i(b['supervisor_id']);
      target['join_date'] = _parseDate(b['join_date']);
      target['role'] = asStr(b['role'], 'employee');
      if (b.containsKey('is_active')) target['is_active'] = asBool(b['is_active'], true);
      return MockOut(empJson(target));
    }

    on('POST', '/employees', (c) {
      need(c, ['owner', 'hr']);
      final errs = vEmp(c, null);
      if (errs.isNotEmpty) invalid(errs);
      final role = asStr(c.body['role'], 'employee');
      final e = <String, dynamic>{
        'id': nid(), 'password': 'password123', 'is_active': true,
        'permissions': role == 'employee' ? <String>[] : ['leave.approve'],
      };
      saveEmp(c, e);
      users.add(e);
      audit(c.u, 'employee.create', 'employee', e['id']);
      return MockOut(empJson(e), status: 201, message: 'Karyawan berhasil ditambahkan');
    });

    on('PUT', r'/employees/(\d+)', (c) {
      need(c, ['owner', 'hr']);
      final e = byId(users, c.g[0]);
      if (e.isEmpty) notFound('Karyawan');
      if (c.role == 'hr' && (e['role'] == 'owner' || e['role'] == 'hr')) forbidden();
      final errs = vEmp(c, e['id'] as int);
      if (errs.isNotEmpty) invalid(errs);
      if (e['id'] == c.u['id']) c.body['role'] = e['role'];
      saveEmp(c, e);
      audit(c.u, 'employee.update', 'employee', e['id']);
      return MockOut(empJson(e), message: 'Data karyawan berhasil diperbarui');
    });

    on('POST', r'/employees/(\d+)/deactivate', (c) {
      need(c, ['owner', 'hr']);
      final e = byId(users, c.g[0]);
      if (e.isEmpty) notFound('Karyawan');
      if (e['id'] == c.u['id']) throw MockFail(422, 'Anda tidak dapat menonaktifkan akun sendiri.');
      if (c.role == 'hr' && (e['role'] == 'owner' || e['role'] == 'hr')) forbidden();
      e['is_active'] = false;
      audit(c.u, 'employee.deactivate', 'employee', e['id']);
      return MockOut(empJson(e), message: 'Karyawan dinonaktifkan');
    });

    // ================= MASTER DATA (departments, positions, work-locations, shifts) =================
    Map<String, List<String>> vMaster(String kind, _M b, int? selfId, List<_M> list) {
      final errs = <String, List<String>>{};
      final name = asStr(b['name']).trim();
      if (name.isEmpty) {
        errs['name'] = ['Nama wajib diisi.'];
      } else if (kind != 'shifts' &&
          list.any((x) => (x['name'] as String).toLowerCase() == name.toLowerCase() && x['id'] != selfId)) {
        errs['name'] = ['Nama sudah digunakan.'];
      }
      if (kind == 'work-locations') {
        if (asStr(b['address']).trim().isEmpty) errs['address'] = ['Alamat wajib diisi.'];
        final la = double.tryParse('${b['latitude']}'.replaceAll(',', '.'));
        final lo = double.tryParse('${b['longitude']}'.replaceAll(',', '.'));
        if (la == null || la < -90 || la > 90) errs['latitude'] = ['Latitude tidak valid (-90 s/d 90).'];
        if (lo == null || lo < -180 || lo > 180) errs['longitude'] = ['Longitude tidak valid (-180 s/d 180).'];
        final r = _i(b['attendance_radius_m']);
        if (r == null || r <= 0) errs['attendance_radius_m'] = ['Radius harus bernilai positif.'];
      }
      if (kind == 'shifts') {
        if (Tm.valid(asStr(b['start_time'])) == false) errs['start_time'] = ['Jam mulai tidak valid.'];
        if (Tm.valid(asStr(b['end_time'])) == false) errs['end_time'] = ['Jam selesai tidak valid.'];
        final br = _i(b['break_duration_minutes']);
        final gr = _i(b['grace_period_minutes']);
        if (br == null || br < 0) errs['break_duration_minutes'] = ['Durasi istirahat tidak boleh negatif.'];
        if (gr == null || gr < 0) errs['grace_period_minutes'] = ['Grace period tidak boleh negatif.'];
      }
      return errs;
    }

    void applyMaster(String kind, _M t, _M b) {
      t['name'] = asStr(b['name']).trim();
      if (kind == 'departments' || kind == 'positions') t['description'] = asStr(b['description']).trim();
      if (kind == 'work-locations') {
        t['address'] = asStr(b['address']).trim();
        t['latitude'] = double.parse('${b['latitude']}'.replaceAll(',', '.'));
        t['longitude'] = double.parse('${b['longitude']}'.replaceAll(',', '.'));
        t['attendance_radius_m'] = _i(b['attendance_radius_m']);
      }
      if (kind == 'shifts') {
        t['start_time'] = asStr(b['start_time']).substring(0, 5);
        t['end_time'] = asStr(b['end_time']).substring(0, 5);
        t['break_duration_minutes'] = _i(b['break_duration_minutes']);
        t['grace_period_minutes'] = _i(b['grace_period_minutes']);
      }
      if (b.containsKey('is_active')) t['is_active'] = asBool(b['is_active'], true);
    }

    void crud(String kind, List<_M> list) {
      on('GET', '/$kind', (c) {
        var l = List<_M>.from(list);
        if (c.q['active'] == '1') l = l.where((e) => e['is_active'] == true).toList();
        final s = (c.q['search'] ?? '').toLowerCase();
        if (s.isNotEmpty) l = l.where((e) => '${e['name']}'.toLowerCase().contains(s)).toList();
        return paged(l, c, (e) {
          final m = Map<String, dynamic>.from(e);
          if (kind == 'departments') m['employees_count'] = users.where((u) => u['department_id'] == e['id']).length;
          if (kind == 'positions') m['employees_count'] = users.where((u) => u['position_id'] == e['id']).length;
          if (kind == 'work-locations') m['employees_count'] = users.where((u) => u['location_id'] == e['id']).length;
          return m;
        });
      });
      on('POST', '/$kind', (c) {
        need(c, ['owner', 'hr']);
        final errs = vMaster(kind, c.body, null, list);
        if (errs.isNotEmpty) invalid(errs);
        final t = <String, dynamic>{'id': nid(), 'is_active': true};
        applyMaster(kind, t, c.body);
        list.add(t);
        audit(c.u, '$kind.create', kind, t['id']);
        return MockOut(t, status: 201, message: 'Data berhasil ditambahkan');
      });
      on('PUT', '/$kind/(\\d+)', (c) {
        need(c, ['owner', 'hr']);
        final t = byId(list, c.g[0]);
        if (t.isEmpty) notFound();
        final errs = vMaster(kind, {...t, ...c.body}, t['id'] as int, list);
        if (errs.isNotEmpty) invalid(errs);
        applyMaster(kind, t, {...t, ...c.body});
        audit(c.u, '$kind.update', kind, t['id']);
        return MockOut(t, message: 'Data berhasil diperbarui');
      });
      on('DELETE', '/$kind/(\\d+)', (c) {
        need(c, ['owner', 'hr']);
        final t = byId(list, c.g[0]);
        if (t.isEmpty) notFound();
        if (kind == 'departments' && users.any((u) => u['department_id'] == t['id'])) {
          throw MockFail(409, 'Departemen masih memiliki karyawan. Pindahkan karyawan terlebih dahulu.');
        }
        if (kind == 'positions' && users.any((u) => u['position_id'] == t['id'])) {
          throw MockFail(409, 'Jabatan masih dipakai karyawan. Pindahkan karyawan terlebih dahulu.');
        }
        if (kind == 'work-locations' && schedules.any((s) => s['location_id'] == t['id'])) {
          throw MockFail(409, 'Lokasi kerja sudah dipakai jadwal. Nonaktifkan saja agar histori tetap tersimpan.');
        }
        if (kind == 'shifts' && schedules.any((s) => s['shift_id'] == t['id'])) {
          throw MockFail(409, 'Shift sudah dipakai jadwal. Nonaktifkan saja agar histori tetap tersimpan.');
        }
        list.remove(t);
        audit(c.u, '$kind.delete', kind, t['id']);
        return MockOut(null, message: 'Data berhasil dihapus');
      });
    }

    crud('departments', departments);
    crud('positions', positions);
    crud('work-locations', locations);
    crud('shifts', shifts);

    // ================= SCHEDULES =================
    MockOut listSchedules(_Ctx c, Set<int> sc, {bool hideDraft = false}) {
      var l = schedules.where((s) => sc.contains(s['employee_id'])).toList();
      if (hideDraft) l = l.where((s) => s['status'] != 'draft').toList();
      final from = _parseDate(c.q['from']), to = _parseDate(c.q['to']), date = _parseDate(c.q['date']);
      if (from != null) l = l.where((s) => !(s['work_date'] as DateTime).isBefore(from)).toList();
      if (to != null) l = l.where((s) => !(s['work_date'] as DateTime).isAfter(to)).toList();
      if (date != null) {
        final d1 = _day(date).add(const Duration(days: 1));
        l = l.where((s) => (s['start_at'] as DateTime).isBefore(d1) && (s['end_at'] as DateTime).isAfter(_day(date))).toList();
      }
      final emp = c.qi('employee_id');
      if (emp != null) l = l.where((s) => s['employee_id'] == emp).toList();
      final loc = c.qi('location_id');
      if (loc != null) l = l.where((s) => s['location_id'] == loc).toList();
      final dep = c.qi('department_id');
      if (dep != null) l = l.where((s) => byId(users, s['employee_id'])['department_id'] == dep).toList();
      if ((c.q['status'] ?? '').isNotEmpty) l = l.where((s) => s['status'] == c.q['status']).toList();
      l.sort((a, b) => (a['start_at'] as DateTime).compareTo(b['start_at'] as DateTime));
      return paged(l, c, (s) => schedJson(s));
    }

    on('GET', '/schedules', (c) {
      need(c, ['owner', 'hr']);
      return listSchedules(c, scope(c.u));
    });
    on('GET', '/team/schedules', (c) {
      need(c, ['owner', 'hr', 'supervisor']);
      return listSchedules(c, scope(c.u));
    });
    on('GET', '/my/schedules', (c) => listSchedules(c, {c.u['id'] as int}, hideDraft: true));

    on('GET', r'/schedules/(\d+)', (c) {
      final s = byId(schedules, c.g[0]);
      if (s.isEmpty) notFound('Jadwal');
      if (!scope(c.u).contains(s['employee_id'])) forbidden();
      if (c.role == 'employee' && s['status'] == 'draft') notFound('Jadwal');
      return MockOut(schedJson(s, detail: true));
    });

    // validasi + hitung start_at/end_at di server; overlap ditolak (409)
    Map<String, dynamic> buildSchedule(_Ctx c, int? selfId) {
      final b = c.body, errs = <String, List<String>>{};
      final e = byId(users, b['employee_id']);
      final sh = byId(shifts, b['shift_id']);
      final lo = byId(locations, b['work_location_id']);
      if (e.isEmpty) {
        errs['employee_id'] = ['Karyawan wajib dipilih.'];
      } else if (e['is_active'] != true) {
        errs['employee_id'] = ['Karyawan nonaktif tidak boleh memperoleh jadwal baru.'];
      }
      if (sh.isEmpty) {
        errs['shift_id'] = ['Shift wajib dipilih.'];
      } else if (sh['is_active'] != true) {
        errs['shift_id'] = ['Shift tidak aktif tidak dapat digunakan.'];
      }
      if (lo.isEmpty) {
        errs['work_location_id'] = ['Lokasi kerja wajib dipilih.'];
      } else if (lo['is_active'] != true) {
        errs['work_location_id'] = ['Lokasi nonaktif tidak dapat digunakan untuk jadwal baru.'];
      }
      final wd = _parseDate(b['work_date']);
      if (wd == null) errs['work_date'] = ['Tanggal kerja wajib diisi.'];
      final stT = Tm.parse(asStr(b['start_time'])), enT = Tm.parse(asStr(b['end_time']));
      if (stT == null) errs['start_time'] = ['Jam mulai wajib diisi.'];
      if (enT == null) errs['end_time'] = ['Jam selesai wajib diisi.'];
      if (errs.isNotEmpty) invalid(errs);
      final day = _day(wd!);
      final st = DateTime(day.year, day.month, day.day, stT!.$1, stT.$2);
      var en = DateTime(day.year, day.month, day.day, enT!.$1, enT.$2);
      if (!en.isAfter(st)) en = en.add(const Duration(days: 1)); // shift lintas tengah malam
      final clash = schedules.where((x) =>
          x['employee_id'] == e['id'] && x['status'] != 'cancelled' && x['id'] != selfId &&
          (x['start_at'] as DateTime).isBefore(en) && (x['end_at'] as DateTime).isAfter(st)).firstOrNull;
      if (clash != null) {
        final csh = byId(shifts, clash['shift_id']);
        throw MockFail(409,
            'Jadwal bertabrakan dengan jadwal ${csh['name']} (${_hm(clash['start_at'] as DateTime)}–${_hm(clash['end_at'] as DateTime)}) pada ${_dmy(clash['work_date'] as DateTime)}.',
            code: 'schedule_conflict');
      }
      return {
        'employee_id': e['id'], 'shift_id': sh['id'], 'location_id': lo['id'], 'work_date': day,
        'start_at': st, 'end_at': en, 'notes': asStr(b['notes']).trim().isEmpty ? null : asStr(b['notes']).trim(),
      };
    }

    on('POST', '/schedules', (c) {
      need(c, ['owner', 'hr']);
      final v = buildSchedule(c, null);
      final s = <String, dynamic>{'id': nid(), 'status': 'draft', 'published_at': null, 'created_by': c.u['id'], ...v};
      schedules.add(s);
      hist(s, c.u, 'created');
      audit(c.u, 'schedule.create', 'schedule', s['id']);
      return MockOut(schedJson(s, detail: true), status: 201, message: 'Jadwal disimpan sebagai draft');
    });

    on('PUT', r'/schedules/(\d+)', (c) {
      need(c, ['owner', 'hr']);
      final s = byId(schedules, c.g[0]);
      if (s.isEmpty) notFound('Jadwal');
      if (s['status'] == 'cancelled' || s['status'] == 'completed') {
        throw MockFail(422, 'Jadwal ${s['status']} tidak dapat diubah.');
      }
      final v = buildSchedule(c, s['id'] as int);
      s.addAll(v);
      hist(s, c.u, 'updated', reason: asStr(c.body['reason']).isEmpty ? null : asStr(c.body['reason']));
      if (s['status'] == 'published') {
        notify(s['employee_id'], 'schedule', 'Perubahan jadwal', 'Jadwal ${_dmy(s['work_date'] as DateTime)} diubah menjadi ${_hm(s['start_at'] as DateTime)}–${_hm(s['end_at'] as DateTime)}.', '/schedules/${s['id']}');
      }
      audit(c.u, 'schedule.update', 'schedule', s['id']);
      return MockOut(schedJson(s, detail: true), message: 'Jadwal berhasil diperbarui');
    });

    on('POST', r'/schedules/(\d+)/publish', (c) {
      need(c, ['owner', 'hr']);
      final s = byId(schedules, c.g[0]);
      if (s.isEmpty) notFound('Jadwal');
      if (s['status'] != 'draft') throw MockFail(422, 'Hanya jadwal berstatus draft yang dapat dipublikasikan.');
      s['status'] = 'published';
      s['published_at'] = DateTime.now();
      hist(s, c.u, 'published');
      notify(s['employee_id'], 'schedule', 'Jadwal baru', 'Anda dijadwalkan ${_dmy(s['work_date'] as DateTime)}, ${_hm(s['start_at'] as DateTime)}–${_hm(s['end_at'] as DateTime)}.', '/schedules/${s['id']}');
      audit(c.u, 'schedule.publish', 'schedule', s['id']);
      return MockOut(schedJson(s, detail: true), message: 'Jadwal dipublikasikan');
    });

    on('POST', r'/schedules/(\d+)/cancel', (c) {
      need(c, ['owner', 'hr']);
      final s = byId(schedules, c.g[0]);
      if (s.isEmpty) notFound('Jadwal');
      if (s['status'] != 'draft' && s['status'] != 'published') throw MockFail(422, 'Jadwal ini tidak dapat dibatalkan.');
      final wasPub = s['status'] == 'published';
      s['status'] = 'cancelled';
      final reason = asStr(c.body['reason']).trim();
      hist(s, c.u, 'cancelled', reason: reason.isEmpty ? null : reason);
      if (wasPub) {
        notify(s['employee_id'], 'schedule', 'Jadwal dibatalkan', 'Jadwal ${_dmy(s['work_date'] as DateTime)} dibatalkan.${reason.isEmpty ? '' : ' Alasan: $reason'}', '/schedules/${s['id']}');
      }
      audit(c.u, 'schedule.cancel', 'schedule', s['id']);
      return MockOut(schedJson(s, detail: true), message: 'Jadwal dibatalkan');
    });

    on('DELETE', r'/schedules/(\d+)', (c) {
      need(c, ['owner', 'hr']);
      final s = byId(schedules, c.g[0]);
      if (s.isEmpty) notFound('Jadwal');
      if (s['status'] != 'draft') throw MockFail(422, 'Hanya draft jadwal yang dapat dihapus. Gunakan pembatalan untuk jadwal lain.');
      if (attendance.any((a) => a['schedule_id'] == s['id'])) throw MockFail(422, 'Jadwal sudah memiliki transaksi absensi.');
      schedules.remove(s);
      audit(c.u, 'schedule.delete', 'schedule', s['id']);
      return MockOut(null, message: 'Draft jadwal dihapus');
    });

    // ================= ATTENDANCE =================
    MockOut punch(_Ctx c, bool checkIn) {
      final s = byId(schedules, c.body['schedule_id']);
      if (s.isEmpty || s['employee_id'] != c.u['id']) notFound('Jadwal');
      if (s['status'] != 'published') {
        throw MockFail(422, 'Jadwal ini belum dipublikasikan atau sudah tidak aktif.', code: 'no_active_schedule');
      }
      final now = DateTime.now(); // waktu resmi = waktu server
      final st = s['start_at'] as DateTime, en = s['end_at'] as DateTime;
      final a = attendance.where((x) => x['schedule_id'] == s['id']).firstOrNull;
      if (checkIn) {
        if (a != null && a['check_in_at'] != null) {
          throw MockFail(409, 'Anda sudah check-in pukul ${_hm(a['check_in_at'] as DateTime)}.', code: 'already_checked_in');
        }
        final open = st.subtract(const Duration(minutes: 60));
        if (now.isBefore(open)) throw MockFail(422, 'Check-in baru dibuka pukul ${_hm(open)}.', code: 'too_early');
        if (now.isAfter(en)) throw MockFail(422, 'Jadwal ini sudah berakhir.', code: 'schedule_ended');
      } else {
        if (a == null || a['check_in_at'] == null) {
          throw MockFail(422, 'Anda belum check-in pada jadwal ini.', code: 'not_checked_in');
        }
        if (a['check_out_at'] != null) {
          throw MockFail(409, 'Anda sudah check-out pukul ${_hm(a['check_out_at'] as DateTime)}.', code: 'already_checked_out');
        }
      }
      final lat = double.tryParse('${c.body['latitude']}');
      final lng = double.tryParse('${c.body['longitude']}');
      final acc = double.tryParse('${c.body['accuracy_m']}') ?? 9999;
      if (lat == null || lng == null) invalid({'latitude': ['Koordinat lokasi tidak valid.']});
      if (acc > 50) {
        throw MockFail(422, 'Akurasi GPS terlalu rendah (±${acc.round()} m, maksimal 50 m). Pindah ke area terbuka lalu coba lagi.', code: 'low_accuracy');
      }
      final loc = byId(locations, s['location_id']);
      final radius = (loc['attendance_radius_m'] as num).toDouble();
      final dist = _hav(lat, lng, (loc['latitude'] as num).toDouble(), (loc['longitude'] as num).toDouble());
      if (dist > radius) {
        throw MockFail(422, 'Anda berada ${dist.round()} m dari ${loc['name']} (maksimal ${radius.round()} m). Dekati lokasi kerja lalu coba lagi.', code: 'outside_geofence');
      }
      if (checkIn) {
        final sh = byId(shifts, s['shift_id']);
        final grace = (sh['grace_period_minutes'] as int?) ?? 0;
        final late = now.isAfter(st.add(Duration(minutes: grace)));
        attendance.add({
          'id': nid(), 'schedule_id': s['id'], 'employee_id': s['employee_id'], 'check_in_at': now,
          'check_out_at': null, 'status': late ? 'late' : 'present',
          'check_in_distance_m': double.parse(dist.toStringAsFixed(1)),
          'check_in_accuracy_m': double.parse(acc.toStringAsFixed(1)), 'check_out_accuracy_m': null,
          'notes': null,
        });
        audit(c.u, 'attendance.check_in', 'schedule', s['id']);
      } else {
        a!['check_out_at'] = now;
        a['check_out_accuracy_m'] = double.parse(acc.toStringAsFixed(1));
        audit(c.u, 'attendance.check_out', 'schedule', s['id']);
      }
      return MockOut(attRow(s), status: 201, message: checkIn ? 'Check-in berhasil' : 'Check-out berhasil');
    }

    on('POST', '/attendance/check-in', (c) => punch(c, true));
    on('POST', '/attendance/check-out', (c) => punch(c, false));

    on('GET', '/attendance/me', (c) {
      final now = DateTime.now();
      var l = schedules.where((s) =>
          s['employee_id'] == c.u['id'] && (s['status'] == 'published' || s['status'] == 'completed') &&
          (s['start_at'] as DateTime).isBefore(now)).toList();
      final from = _parseDate(c.q['from']), to = _parseDate(c.q['to']);
      if (from != null) l = l.where((s) => !(s['work_date'] as DateTime).isBefore(from)).toList();
      if (to != null) l = l.where((s) => !(s['work_date'] as DateTime).isAfter(to)).toList();
      l.sort((a, b) => (b['start_at'] as DateTime).compareTo(a['start_at'] as DateTime));
      var rows = l.map(attRow).toList();
      if ((c.q['status'] ?? '').isNotEmpty) rows = rows.where((r) => r['status'] == c.q['status']).toList();
      return paged(rows, c, (r) => r);
    });

    on('GET', '/attendance', (c) {
      need(c, ['owner', 'hr', 'supervisor']);
      final day = _day(_parseDate(c.q['date']) ?? DateTime.now());
      var rows = rowsForDay(day, scope(c.u));
      final dep = c.qi('department_id'), loc = c.qi('location_id');
      if (dep != null) rows = rows.where((r) => (r['department'] as _M?)?['id'] == dep).toList();
      if (loc != null) rows = rows.where((r) => ((r['schedule'] as _M)['work_location'] as _M)['id'] == loc).toList();
      if ((c.q['status'] ?? '').isNotEmpty) rows = rows.where((r) => r['status'] == c.q['status']).toList();
      rows.sort((a, b) => ((a['schedule'] as _M)['start_at'] as String).compareTo((b['schedule'] as _M)['start_at'] as String));
      return paged(rows, c, (r) => r, extra: {'summary': stats(rowsForDay(day, scope(c.u)))});
    });

    _M corrJson(_M r) {
      final a = byId(attendance, r['attendance_id']);
      final s = a.isEmpty ? <String, dynamic>{} : byId(schedules, a['schedule_id']);
      return {
        'id': r['id'], 'attendance_id': r['attendance_id'],
        'employee': empRef(byId(users, r['employee_id'])),
        'reason': r['reason'], 'status': r['status'],
        'requested_check_in_at': _t(r['requested_check_in_at']),
        'requested_check_out_at': _t(r['requested_check_out_at']),
        'reviewer': r['reviewed_by'] == null ? null : byId(users, r['reviewed_by'])['name'],
        'reviewed_at': _t(r['reviewed_at']), 'review_note': r['review_note'],
        'created_at': _t(r['created_at']),
        'attendance': a.isEmpty ? null : attRow(s),
      };
    }

    on('GET', r'/attendance/(\d+)', (c) {
      final a = byId(attendance, c.g[0]);
      if (a.isEmpty) notFound('Absensi');
      if (c.role == 'employee' && a['employee_id'] != c.u['id']) forbidden();
      if (c.role == 'supervisor' && !scope(c.u).contains(a['employee_id'])) forbidden();
      final s = byId(schedules, a['schedule_id']);
      return MockOut({
        ...attRow(s),
        'corrections': corrections
            .where((r) => r['attendance_id'] == a['id'])
            .map(corrJson)
            .toList(),
      });
    });

    // ================= ATTENDANCE CORRECTIONS =================
    bool canReviewCorrection(_M u, _M r) {
      if (u['role'] == 'owner' || u['role'] == 'hr') return true;
      return u['role'] == 'supervisor' &&
          (u['permissions'] as List).contains('leave.approve') &&
          scope(u).contains(r['employee_id']);
    }

    on('GET', '/attendance-corrections', (c) {
      final reviewer = c.role == 'owner' || c.role == 'hr' ||
          (c.role == 'supervisor' && (c.u['permissions'] as List).contains('leave.approve'));
      var l = corrections.toList();
      if (!reviewer || c.q['mine'] == '1') {
        l = l.where((r) => r['employee_id'] == c.u['id']).toList();
      } else {
        final sc = scope(c.u);
        l = l.where((r) => sc.contains(r['employee_id'])).toList();
      }
      final aid = c.qi('attendance_id');
      if (aid != null) l = l.where((r) => r['attendance_id'] == aid).toList();
      if ((c.q['status'] ?? '').isNotEmpty) l = l.where((r) => r['status'] == c.q['status']).toList();
      l.sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
      return paged(l, c, corrJson);
    });

    on('GET', r'/attendance-corrections/(\d+)', (c) {
      final r = byId(corrections, c.g[0]);
      if (r.isEmpty) notFound('Koreksi absensi');
      if (r['employee_id'] != c.u['id'] && !canReviewCorrection(c.u, r)) forbidden();
      return MockOut(corrJson(r));
    });

    on('POST', r'/attendance/(\d+)/corrections', (c) {
      final a = byId(attendance, c.g[0]);
      if (a.isEmpty) notFound('Absensi');
      if (a['employee_id'] != c.u['id']) forbidden();
      if (a['status'] == 'corrected') {
        throw MockFail(422, 'Absensi ini sudah dikoreksi.');
      }
      if (corrections.any((r) => r['attendance_id'] == a['id'] && r['status'] == 'pending')) {
        throw MockFail(409, 'Masih ada pengajuan koreksi yang menunggu review untuk absensi ini.');
      }
      final reason = asStr(c.body['reason']).trim();
      final ci = _parseDate(c.body['requested_check_in_at']);
      final co = _parseDate(c.body['requested_check_out_at']);
      final errs = <String, List<String>>{};
      if (reason.isEmpty) errs['reason'] = ['Alasan koreksi wajib diisi.'];
      if (ci == null && co == null) {
        errs['requested_check_in_at'] = ['Isi minimal salah satu jam masuk atau jam keluar yang dikoreksi.'];
      }
      if (ci != null && co != null && !co.isAfter(ci)) {
        errs['requested_check_out_at'] = ['Jam keluar harus setelah jam masuk.'];
      }
      if (errs.isNotEmpty) invalid(errs);
      final r = <String, dynamic>{
        'id': nid(), 'attendance_id': a['id'], 'employee_id': c.u['id'],
        'reason': reason, 'requested_check_in_at': ci, 'requested_check_out_at': co,
        'status': 'pending', 'reviewed_by': null, 'reviewed_at': null, 'review_note': null,
        'created_at': DateTime.now(),
      };
      corrections.add(r);
      final approvers = <int>{
        ...users.where((u) => u['role'] == 'hr' || u['role'] == 'owner').map((u) => u['id'] as int),
        ...users.where((u) => u['role'] == 'supervisor' &&
                (u['permissions'] as List).contains('leave.approve') &&
                scope(u).contains(a['employee_id'])).map((u) => u['id'] as int),
      };
      for (final id in approvers) {
        notify(id, 'attendance', 'Pengajuan koreksi absensi',
            '${c.u['name']} mengajukan koreksi absensi. Tinjau pengajuan tersebut.', '/attendance/corrections');
      }
      audit(c.u, 'attendance.correction_request', 'attendance_correction', r['id']);
      return MockOut(corrJson(r), status: 201, message: 'Pengajuan koreksi dikirim');
    });

    MockOut decideCorrection(_Ctx c, String to) {
      final r = byId(corrections, c.g[0]);
      if (r.isEmpty) notFound('Koreksi absensi');
      if (!canReviewCorrection(c.u, r) || r['employee_id'] == c.u['id']) forbidden();
      if (r['status'] != 'pending') throw MockFail(409, 'Pengajuan koreksi ini sudah diproses.');
      final note = asStr(c.body['review_note']).trim();
      if (to == 'rejected' && note.isEmpty) invalid({'review_note': ['Alasan penolakan wajib diisi.']});
      r['status'] = to;
      r['reviewed_by'] = c.u['id'];
      r['reviewed_at'] = DateTime.now();
      r['review_note'] = note.isEmpty ? null : note;
      if (to == 'approved') {
        final a = byId(attendance, r['attendance_id']);
        if (r['requested_check_in_at'] != null) a['check_in_at'] = r['requested_check_in_at'];
        if (r['requested_check_out_at'] != null) a['check_out_at'] = r['requested_check_out_at'];
        a['status'] = 'corrected';
        a['notes'] = 'Dikoreksi: ${r['reason']}';
        audit(c.u, 'attendance.correct', 'attendance', a['id']);
      }
      notify(r['employee_id'], 'attendance',
          to == 'approved' ? 'Koreksi absensi disetujui' : 'Koreksi absensi ditolak',
          to == 'approved' ? 'Koreksi absensi Anda disetujui dan data telah diperbarui.' : 'Koreksi absensi ditolak.${note.isEmpty ? '' : ' Catatan: $note'}',
          '/attendance');
      audit(c.u, 'attendance.correction_$to', 'attendance_correction', r['id']);
      return MockOut(corrJson(r), message: to == 'approved' ? 'Koreksi disetujui' : 'Koreksi ditolak');
    }

    on('POST', r'/attendance-corrections/(\d+)/approve', (c) => decideCorrection(c, 'approved'));
    on('POST', r'/attendance-corrections/(\d+)/reject', (c) => decideCorrection(c, 'rejected'));
  }
}

class V0 {
  static String? email(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'invalid';
}

class Tm {
  static (int, int)? parse(String s) {
    final p = s.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
    return (h, m);
  }

  static bool valid(String s) => parse(s) != null;
}
