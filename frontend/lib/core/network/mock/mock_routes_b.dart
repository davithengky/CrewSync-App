part of 'mock_server.dart';

extension MockRoutesB on MockServer {
  static const _imgExt = ['jpg', 'jpeg', 'png', 'webp'];

  void validateFile(MultipartFile f) {
    final ext = f.filename?.split('.').last.toLowerCase() ?? '';
    if (!_imgExt.contains(ext)) invalid({'file': ['Format file tidak didukung. Gunakan JPG, PNG, atau WEBP.']});
    if (f.length > 5 * 1024 * 1024) invalid({'file': ['Ukuran file maksimal 5 MB.']});
  }

  _M asgJson(_M a) => {
        'id': a['id'], 'task_id': a['task_id'], 'employee': empRef(byId(users, a['employee_id'])),
        'status': a['status'], 'started_at': _t(a['started_at']), 'submitted_at': _t(a['submitted_at']),
        'reviewed_at': _t(a['reviewed_at']),
        'reviewer': a['reviewed_by'] == null ? null : byId(users, a['reviewed_by'])['name'],
        'review_note': a['review_note'], 'submission_note': a['submission_note'],
        'attachments': attachments.where((x) => x['assignment_id'] == a['id']).map((x) => {
              'id': x['id'], 'original_name': x['original_name'], 'mime_type': x['mime_type'], 'file_size': x['file_size'],
            }).toList(),
        'comments_count': comments.where((x) => x['assignment_id'] == a['id']).length,
      };

  List<_M> visibleAsg(_M t, _M u) {
    var l = assignments.where((a) => a['task_id'] == t['id']).toList();
    if (u['role'] != 'owner' && u['role'] != 'hr') {
      final sc = scope(u);
      l = l.where((a) => sc.contains(a['employee_id'])).toList();
    }
    return l;
  }

  _M taskJson(_M t, _M u) {
    final asgs = visibleAsg(t, u);
    return {
      'id': t['id'], 'title': t['title'], 'description': t['description'], 'priority': t['priority'],
      'due_at': _t(t['due_at']), 'created_at': _t(t['created_at']),
      'work_location': refOf(byId(locations, t['location_id'])),
      'created_by': refOf(byId(users, t['created_by'])),
      'status': aggStatus(asgs),
      'assignments': asgs.map(asgJson).toList(),
    };
  }

  _M asgFor(_Ctx c, {bool mine = false, bool review = false}) {
    final a = byId(assignments, c.g[0]);
    if (a.isEmpty) notFound('Penugasan');
    if (mine && a['employee_id'] != c.u['id']) forbidden();
    if (review) {
      if (c.role != 'owner' && !(c.role == 'supervisor' && scope(c.u).contains(a['employee_id']))) forbidden();
    }
    if (!mine && !review && !scope(c.u).contains(a['employee_id']) && c.role != 'owner' && c.role != 'hr') forbidden();
    return a;
  }

  _M leaveJson(_M l) => {
        'id': l['id'], 'employee': empRef(byId(users, l['employee_id'])),
        'leave_type': refOf(byId(leaveTypes, l['leave_type_id'])),
        'start_date': _iso(l['start_date'] as DateTime), 'end_date': _iso(l['end_date'] as DateTime),
        'reason': l['reason'], 'status': l['status'], 'attachment_name': l['attachment_name'],
        'reviewer': l['reviewed_by'] == null ? null : byId(users, l['reviewed_by'])['name'],
        'reviewed_at': _t(l['reviewed_at']), 'review_note': l['review_note'], 'created_at': _t(l['created_at']),
      };

  bool canReviewLeave(_M u, _M l) {
    if (u['role'] == 'owner' || u['role'] == 'hr') return true;
    return u['role'] == 'supervisor' && (u['permissions'] as List).contains('leave.approve') &&
        scope(u).contains(l['employee_id']);
  }

  _M reviewJson(_M r) => {
        'id': r['id'], 'employee': empRef(byId(users, r['employee_id'])),
        'reviewer': refOf(byId(users, r['reviewer_id'])),
        'period_start': _iso(r['period_start'] as DateTime), 'period_end': _iso(r['period_end'] as DateTime),
        'total_score': r['total_score'], 'comments': r['comments'], 'status': 'final',
        'items': criteria.map((c) => {
              'criteria_id': c['id'], 'name': c['name'], 'weight': c['weight'],
              'score': (r['scores'] as Map)[c['id']] ?? 0,
            }).toList(),
      };

  void registerB() {
    // ================= TASKS =================
    MockOut listTasks(_Ctx c, bool mine) {
      var l = tasks.toList();
      if (mine || c.role == 'employee') {
        l = l.where((t) => assignments.any((a) => a['task_id'] == t['id'] && a['employee_id'] == c.u['id'])).toList();
      } else if (c.role == 'supervisor') {
        l = l.where((t) => t['created_by'] == c.u['id'] || visibleAsg(t, c.u).isNotEmpty).toList();
      }
      final st = c.q['status'] ?? '';
      if (st.isNotEmpty) {
        l = l.where((t) {
          final v = (mine || c.role == 'employee')
              ? assignments.where((a) => a['task_id'] == t['id'] && a['employee_id'] == c.u['id'])
              : visibleAsg(t, c.u);
          return v.any((a) => a['status'] == st);
        }).toList();
      }
      if ((c.q['priority'] ?? '').isNotEmpty) l = l.where((t) => t['priority'] == c.q['priority']).toList();
      final dl = c.q['deadline'] ?? '';
      final now = DateTime.now();
      if (dl.isNotEmpty) {
        l = l.where((t) {
          final d = t['due_at'] as DateTime?;
          if (d == null) return false;
          final done = aggStatus(visibleAsg(t, c.u)) == 'approved';
          if (dl == 'overdue') return d.isBefore(now) && !done;
          if (dl == 'today') return DateUtils0.same(d, now);
          if (dl == 'week') return d.isAfter(now.subtract(const Duration(days: 1))) && d.isBefore(now.add(const Duration(days: 7)));
          return true;
        }).toList();
      }
      l.sort((a, b) {
        final da = a['due_at'] as DateTime?, db = b['due_at'] as DateTime?;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
      return paged(l, c, (t) => taskJson(t, c.u));
    }

    on('GET', '/tasks', (c) => listTasks(c, false));
    on('GET', '/my/tasks', (c) => listTasks(c, true));

    on('GET', r'/tasks/(\d+)', (c) {
      final t = byId(tasks, c.g[0]);
      if (t.isEmpty) notFound('Tugas');
      final vis = visibleAsg(t, c.u);
      if (c.role == 'employee' && !vis.any((a) => a['employee_id'] == c.u['id'])) forbidden();
      if (c.role == 'supervisor' && vis.isEmpty && t['created_by'] != c.u['id']) forbidden();
      return MockOut(taskJson(t, c.u));
    });

    on('POST', '/tasks', (c) {
      need(c, ['owner', 'supervisor']);
      final b = c.body, errs = <String, List<String>>{};
      if (asStr(b['title']).trim().isEmpty) errs['title'] = ['Judul tugas wajib diisi.'];
      if (!['low', 'medium', 'high', 'urgent'].contains(b['priority'])) errs['priority'] = ['Prioritas tidak valid.'];
      final ids = asList(b['employee_ids']).map(_i).whereType<int>().toList();
      if (ids.isEmpty) errs['employee_ids'] = ['Pilih minimal satu penerima tugas.'];
      if (errs.isNotEmpty) invalid(errs);
      final sc = scope(c.u);
      if (ids.any((i) => !sc.contains(i))) {
        throw MockFail(403, 'Ada penerima tugas di luar cakupan tim Anda.');
      }
      if (ids.any((i) => byId(users, i)['is_active'] != true)) {
        invalid({'employee_ids': ['Karyawan nonaktif tidak dapat menerima tugas.']});
      }
      final t = <String, dynamic>{
        'id': nid(), 'title': asStr(b['title']).trim(), 'description': asStr(b['description']).trim(),
        'priority': b['priority'], 'due_at': _parseDate(b['due_at']), 'location_id': _i(b['work_location_id']),
        'created_by': c.u['id'], 'created_at': DateTime.now(),
      };
      tasks.add(t);
      for (final i in ids) {
        assignments.add({'id': nid(), 'task_id': t['id'], 'employee_id': i, 'status': 'todo', 'started_at': null,
          'submitted_at': null, 'submission_note': null, 'review_note': null, 'reviewed_at': null, 'reviewed_by': null});
        notify(i, 'task', 'Tugas baru', '${t['title']} dari ${c.u['name']}.', '/tasks/${t['id']}');
      }
      audit(c.u, 'task.create', 'task', t['id']);
      return MockOut(taskJson(t, c.u), status: 201, message: 'Tugas berhasil dibuat');
    });

    on('PUT', r'/tasks/(\d+)', (c) {
      need(c, ['owner', 'supervisor']);
      final t = byId(tasks, c.g[0]);
      if (t.isEmpty) notFound('Tugas');
      if (c.role == 'supervisor' && t['created_by'] != c.u['id'] && visibleAsg(t, c.u).isEmpty) forbidden();
      final b = c.body, errs = <String, List<String>>{};
      if (asStr(b['title']).trim().isEmpty) errs['title'] = ['Judul tugas wajib diisi.'];
      if (!['low', 'medium', 'high', 'urgent'].contains(b['priority'])) errs['priority'] = ['Prioritas tidak valid.'];
      if (errs.isNotEmpty) invalid(errs);
      t['title'] = asStr(b['title']).trim();
      t['description'] = asStr(b['description']).trim();
      t['priority'] = b['priority'];
      t['due_at'] = _parseDate(b['due_at']);
      t['location_id'] = _i(b['work_location_id']);
      audit(c.u, 'task.update', 'task', t['id']);
      return MockOut(taskJson(t, c.u), message: 'Tugas berhasil diperbarui');
    });

    on('POST', r'/tasks/(\d+)/assignments', (c) {
      need(c, ['owner', 'supervisor']);
      final t = byId(tasks, c.g[0]);
      if (t.isEmpty) notFound('Tugas');
      if (c.role == 'supervisor' && t['created_by'] != c.u['id'] && visibleAsg(t, c.u).isEmpty) forbidden();
      final ids = asList(c.body['employee_ids']).map(_i).whereType<int>().toList();
      final errs = <String, List<String>>{};
      if (ids.isEmpty) errs['employee_ids'] = ['Pilih minimal satu penerima tugas.'];
      final sc = scope(c.u);
      if (ids.any((i) => !sc.contains(i))) {
        throw MockFail(403, 'Ada penerima tugas di luar cakupan tim Anda.');
      }
      if (ids.any((i) => byId(users, i)['is_active'] != true)) {
        errs['employee_ids'] = ['Karyawan nonaktif tidak dapat menerima tugas.'];
      }
      if (ids.any((i) => assignments.any((a) => a['task_id'] == t['id'] && a['employee_id'] == i))) {
        errs['employee_ids'] = ['Sebagian karyawan sudah menerima tugas ini.'];
      }
      if (errs.isNotEmpty) invalid(errs);
      for (final i in ids) {
        assignments.add({'id': nid(), 'task_id': t['id'], 'employee_id': i, 'status': 'todo', 'started_at': null,
          'submitted_at': null, 'submission_note': null, 'review_note': null, 'reviewed_at': null, 'reviewed_by': null});
        notify(i, 'task', 'Tugas baru', '${t['title']} dari ${c.u['name']}.', '/tasks/${t['id']}');
      }
      audit(c.u, 'task.assign', 'task', t['id']);
      return MockOut(taskJson(t, c.u), status: 201, message: 'Penerima tugas ditambahkan');
    });

    on('GET', r'/task-attachments/(\d+)', (c) {
      final at = byId(attachments, c.g[0]);
      if (at.isEmpty) notFound('Bukti tugas');
      final a = byId(assignments, at['assignment_id']);
      if (a.isEmpty) notFound('Penugasan');
      // Verifikasi akses: employee pemilik atau reviewer (owner/supervisor dengan scope)
      final mine = a['employee_id'] == c.u['id'];
      final canReview = c.role == 'owner' || (c.role == 'supervisor' && scope(c.u).contains(a['employee_id']));
      if (!mine && !canReview) forbidden();
      // Mock: kembalikan byte dummy (1x1 PNG transparan) untuk demo
      // Pada backend asli, ini akan mengembalikan binary file dari storage
      return MockOut({'bytes': 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='}, 
          message: 'File attachment');
    });

    on('DELETE', r'/task-attachments/(\d+)', (c) {
      final at = byId(attachments, c.g[0]);
      if (at.isEmpty) notFound('Bukti tugas');
      final a = byId(assignments, at['assignment_id']);
      if (a.isEmpty) notFound('Penugasan');
      if (a['employee_id'] != c.u['id']) forbidden();
      if (a['status'] != 'in_progress') {
        throw MockFail(422, 'Bukti hanya dapat dihapus saat tugas berstatus In Progress.');
      }
      attachments.remove(at);
      audit(c.u, 'task.attachment_delete', 'task_attachment', at['id']);
      return MockOut(null, message: 'Bukti dihapus');
    });

    Never badTransition(String from, String to) =>
        throw MockFail(422, 'Transisi status tidak valid: ${_cap(from)} → ${_cap(to)}.', code: 'invalid_transition');

    on('POST', r'/task-assignments/(\d+)/start', (c) {
      final a = asgFor(c, mine: true);
      if (a['status'] != 'todo' && a['status'] != 'revision_requested') badTransition(a['status'], 'in_progress');
      a['status'] = 'in_progress';
      a['started_at'] ??= DateTime.now();
      audit(c.u, 'task.start', 'task_assignment', a['id']);
      return MockOut(asgJson(a), message: 'Tugas dimulai');
    });

    on('POST', r'/task-assignments/(\d+)/attachments', (c) {
      final a = asgFor(c, mine: true);
      if (a['status'] != 'in_progress') throw MockFail(422, 'Bukti hanya dapat diunggah saat tugas berstatus In Progress.');
      final f = c.files['file'];
      if (f == null) invalid({'file': ['File bukti wajib dipilih.']});
      validateFile(f);
      final at = {
        'id': nid(), 'assignment_id': a['id'], 'original_name': f.filename ?? 'bukti.jpg',
        'mime_type': 'image/${(f.filename ?? 'jpg').split('.').last.toLowerCase().replaceAll('jpg', 'jpeg')}',
        'file_size': f.length, 'created_at': DateTime.now(),
      };
      attachments.add(at);
      return MockOut({'id': at['id'], 'original_name': at['original_name'], 'mime_type': at['mime_type'], 'file_size': at['file_size']},
          status: 201, message: 'Bukti berhasil diunggah');
    });

    on('POST', r'/task-assignments/(\d+)/submit', (c) {
      final a = asgFor(c, mine: true);
      if (a['status'] != 'in_progress') badTransition(a['status'], 'submitted');
      if (!attachments.any((x) => x['assignment_id'] == a['id'])) {
        invalid({'attachments': ['Unggah minimal satu bukti penyelesaian sebelum mengirim tugas.']});
      }
      a['status'] = 'submitted';
      a['submitted_at'] = DateTime.now();
      a['submission_note'] = asStr(c.body['note']).trim();
      final t = byId(tasks, a['task_id']);
      notify(t['created_by'], 'task', 'Tugas menunggu review', '${c.u['name']} mengirim "${t['title']}".', '/tasks/${t['id']}');
      audit(c.u, 'task.submit', 'task_assignment', a['id']);
      return MockOut(asgJson(a), message: 'Tugas berhasil dikirim');
    });

    on('POST', r'/task-assignments/(\d+)/approve', (c) {
      final a = asgFor(c, review: true);
      if (a['status'] != 'submitted') badTransition(a['status'], 'approved');
      a['status'] = 'approved';
      a['reviewed_by'] = c.u['id'];
      a['reviewed_at'] = DateTime.now();
      a['review_note'] = asStr(c.body['note']).trim().isEmpty ? null : asStr(c.body['note']).trim();
      final t = byId(tasks, a['task_id']);
      notify(a['employee_id'], 'task', 'Tugas disetujui', '"${t['title']}" telah disetujui.', '/tasks/${t['id']}');
      audit(c.u, 'task.approve', 'task_assignment', a['id']);
      return MockOut(asgJson(a), message: 'Tugas disetujui');
    });

    on('POST', r'/task-assignments/(\d+)/request-revision', (c) {
      final a = asgFor(c, review: true);
      if (a['status'] != 'submitted') badTransition(a['status'], 'revision_requested');
      final note = asStr(c.body['note']).trim();
      if (note.isEmpty) invalid({'note': ['Catatan revisi wajib diisi.']});
      a['status'] = 'revision_requested';
      a['reviewed_by'] = c.u['id'];
      a['reviewed_at'] = DateTime.now();
      a['review_note'] = note;
      final t = byId(tasks, a['task_id']);
      notify(a['employee_id'], 'task', 'Revisi diminta', '"${t['title']}": $note', '/tasks/${t['id']}');
      audit(c.u, 'task.request_revision', 'task_assignment', a['id']);
      return MockOut(asgJson(a), message: 'Permintaan revisi dikirim');
    });

    on('GET', r'/task-assignments/(\d+)/comments', (c) {
      final a = asgFor(c, mine: c.role == 'employee');
      final l = comments.where((x) => x['assignment_id'] == a['id']).toList();
      return MockOut(l.map((x) => {
            'id': x['id'], 'user': refOf(byId(users, x['user_id'])), 'body': x['body'], 'created_at': _t(x['created_at']),
          }).toList());
    });

    on('POST', r'/task-assignments/(\d+)/comments', (c) {
      final a = asgFor(c, mine: c.role == 'employee');
      final body = asStr(c.body['body']).trim();
      if (body.isEmpty) invalid({'body': ['Komentar tidak boleh kosong.']});
      final x = {'id': nid(), 'assignment_id': a['id'], 'user_id': c.u['id'], 'body': body, 'created_at': DateTime.now()};
      comments.add(x);
      final t = byId(tasks, a['task_id']);
      final target = c.u['id'] == a['employee_id'] ? t['created_by'] : a['employee_id'];
      notify(target, 'task', 'Komentar baru', '${c.u['name']} berkomentar pada "${t['title']}".', '/tasks/${t['id']}');
      return MockOut({'id': x['id'], 'user': refOf(c.u), 'body': body, 'created_at': _t(x['created_at'])}, status: 201);
    });

    // ================= LEAVE =================
    on('GET', '/leave-types', (c) => MockOut(leaveTypes));

    on('GET', '/leave-requests', (c) {
      var l = leaves.toList();
      final mine = c.q['mine'] == '1' || c.role == 'employee';
      if (mine) {
        l = l.where((x) => x['employee_id'] == c.u['id']).toList();
      } else {
        if (c.role == 'supervisor' && !(c.u['permissions'] as List).contains('leave.approve')) forbidden();
        final sc = scope(c.u);
        l = l.where((x) => sc.contains(x['employee_id']) && x['employee_id'] != c.u['id']).toList();
      }
      if ((c.q['status'] ?? '').isNotEmpty) l = l.where((x) => x['status'] == c.q['status']).toList();
      final tp = c.qi('leave_type_id');
      if (tp != null) l = l.where((x) => x['leave_type_id'] == tp).toList();
      final from = _parseDate(c.q['from']), to = _parseDate(c.q['to']);
      if (from != null) l = l.where((x) => !(x['end_date'] as DateTime).isBefore(from)).toList();
      if (to != null) l = l.where((x) => !(x['start_date'] as DateTime).isAfter(to)).toList();
      l.sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
      return paged(l, c, leaveJson);
    });

    on('GET', r'/leave-requests/(\d+)', (c) {
      final l = byId(leaves, c.g[0]);
      if (l.isEmpty) notFound('Pengajuan');
      if (l['employee_id'] != c.u['id'] && !canReviewLeave(c.u, l)) forbidden();
      return MockOut(leaveJson(l));
    });

    on('POST', '/leave-requests', (c) {
      final b = c.body, errs = <String, List<String>>{};
      final tp = byId(leaveTypes, b['leave_type_id']);
      if (tp.isEmpty) errs['leave_type_id'] = ['Jenis pengajuan wajib dipilih.'];
      final sd = _parseDate(b['start_date']), ed = _parseDate(b['end_date']);
      if (sd == null) errs['start_date'] = ['Tanggal mulai wajib diisi.'];
      if (ed == null) errs['end_date'] = ['Tanggal selesai wajib diisi.'];
      if (sd != null && ed != null && ed.isBefore(sd)) errs['end_date'] = ['Tanggal selesai tidak boleh sebelum tanggal mulai.'];
      if (asStr(b['reason']).trim().isEmpty) errs['reason'] = ['Alasan wajib diisi.'];
      final f = c.files['attachment'];
      if (tp.isNotEmpty && tp['requires_attachment'] == true && f == null) {
        errs['attachment'] = ['Jenis ini wajib melampirkan dokumen pendukung.'];
      }
      if (f != null) validateFile(f);
      if (errs.isNotEmpty) invalid(errs);
      final l = <String, dynamic>{
        'id': nid(), 'employee_id': c.u['id'], 'leave_type_id': tp['id'], 'start_date': _day(sd!), 'end_date': _day(ed!),
        'reason': asStr(b['reason']).trim(), 'status': 'pending', 'attachment_name': f?.filename,
        'reviewed_by': null, 'reviewed_at': null, 'review_note': null, 'created_at': DateTime.now(),
      };
      leaves.add(l);
      final approvers = <int>{
        ...users.where((u) => u['role'] == 'hr').map((u) => u['id'] as int),
        if (c.u['supervisor_id'] != null && (byId(users, c.u['supervisor_id'])['permissions'] as List).contains('leave.approve'))
          c.u['supervisor_id'] as int,
      };
      for (final a in approvers) {
        notify(a, 'leave', 'Pengajuan ${tp['name']} baru', '${c.u['name']} mengajukan ${tp['name']}.', '/leave/${l['id']}');
      }
      audit(c.u, 'leave.create', 'leave_request', l['id']);
      return MockOut(leaveJson(l), status: 201, message: 'Pengajuan berhasil dikirim');
    });

    MockOut decide(_Ctx c, String to) {
      final l = byId(leaves, c.g[0]);
      if (l.isEmpty) notFound('Pengajuan');
      if (!canReviewLeave(c.u, l) || l['employee_id'] == c.u['id']) forbidden();
      if (l['status'] != 'pending') throw MockFail(409, 'Pengajuan ini sudah diproses (${_cap(l['status'])}).');
      final note = asStr(c.body['review_note']).trim();
      if (to == 'rejected' && note.isEmpty) invalid({'review_note': ['Alasan penolakan wajib diisi.']});
      l['status'] = to;
      l['reviewed_by'] = c.u['id'];
      l['reviewed_at'] = DateTime.now();
      l['review_note'] = note.isEmpty ? null : note;
      notify(l['employee_id'], 'leave', to == 'approved' ? 'Pengajuan disetujui' : 'Pengajuan ditolak',
          'Pengajuan ${byId(leaveTypes, l['leave_type_id'])['name']} Anda ${to == 'approved' ? 'disetujui' : 'ditolak'}.', '/leave/${l['id']}');
      audit(c.u, 'leave.$to', 'leave_request', l['id']);
      return MockOut(leaveJson(l), message: to == 'approved' ? 'Pengajuan disetujui' : 'Pengajuan ditolak');
    }

    on('POST', r'/leave-requests/(\d+)/approve', (c) => decide(c, 'approved'));
    on('POST', r'/leave-requests/(\d+)/reject', (c) => decide(c, 'rejected'));
    on('POST', r'/leave-requests/(\d+)/cancel', (c) {
      final l = byId(leaves, c.g[0]);
      if (l.isEmpty) notFound('Pengajuan');
      if (l['employee_id'] != c.u['id']) forbidden();
      if (l['status'] != 'pending') throw MockFail(409, 'Hanya pengajuan Pending yang dapat dibatalkan.');
      l['status'] = 'cancelled';
      audit(c.u, 'leave.cancel', 'leave_request', l['id']);
      return MockOut(leaveJson(l), message: 'Pengajuan dibatalkan');
    });

    // ================= NOTIFICATIONS =================
    on('GET', '/notifications', (c) {
      final l = notifications.where((n) => n['user_id'] == c.u['id']).toList()
        ..sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
      final unread = l.where((n) => n['read_at'] == null).length;
      return paged(l, c, (n) => {
            'id': n['id'], 'type': n['type'], 'title': n['title'], 'body': n['body'],
            'data': {'route': n['route']}, 'read_at': _t(n['read_at']), 'created_at': _t(n['created_at']),
          }, extra: {'unread_count': unread});
    });
    on('POST', r'/notifications/(\d+)/read', (c) {
      final n = byId(notifications, c.g[0]);
      if (n.isEmpty || n['user_id'] != c.u['id']) notFound('Notifikasi');
      n['read_at'] ??= DateTime.now();
      return MockOut(null, message: 'Ditandai sudah dibaca');
    });
    on('POST', '/notifications/read-all', (c) {
      for (final n in notifications.where((n) => n['user_id'] == c.u['id'] && n['read_at'] == null)) {
        n['read_at'] = DateTime.now();
      }
      return MockOut(null, message: 'Semua notifikasi ditandai sudah dibaca');
    });

    // ================= DASHBOARD =================
    on('GET', r'/dashboard/(owner|hr|supervisor|employee)', (c) {
      final kind = c.g[0];
      if (c.role != kind) forbidden();
      final today = _day(DateTime.now());
      final sc = scope(c.u);
      final rows = rowsForDay(today, sc);
      final st = stats(rows);
      final att = {...st};
      final activeEmp = users.where((e) => e['is_active'] == true).length;
      final liveAsg = assignments.where((a) => sc.contains(a['employee_id']) && a['status'] != 'approved').toList();

      if (kind == 'owner') {
        final tcount = {for (final s in ['todo', 'in_progress', 'submitted', 'revision_requested', 'approved']) s: assignments.where((a) => a['status'] == s).length};
        final deps = departments.where((d) => d['is_active'] == true).map((d) {
          final members = users.where((u) => u['department_id'] == d['id'] && u['is_active'] == true).toList();
          final ids = members.map((m) => m['id']).toSet();
          final present = rows.where((r) => ids.contains((r['employee'] as _M)['id']) && (r['status'] == 'present' || r['status'] == 'late' || r['status'] == 'corrected')).length;
          return {'name': d['name'], 'employees': members.length, 'present_today': present};
        }).toList();
        final recent = (audits.toList()..sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime)))
            .take(6)
            .map((a) => {
                  'title': _cap((a['action'] as String).replaceAll('.', '_')),
                  'description': 'oleh ${byId(users, a['actor_id'])['name']}',
                  'type': (a['action'] as String).split('.').first,
                  'created_at': _t(a['created_at']),
                })
            .toList();
        return MockOut({
          'total_employees': users.length, 'active_employees': activeEmp,
          'present_today': st['present']! + st['late']!, 'late_today': st['late'],
          'active_tasks': assignments.where((a) => a['status'] != 'approved').length,
          'attendance': att,
          'schedules': {
            'today': rows.length,
            'draft': schedules.where((s) => s['status'] == 'draft').length,
            'cancelled': schedules.where((s) => s['status'] == 'cancelled').length,
            'published': schedules.where((s) => s['status'] == 'published').length,
          },
          'tasks': tcount, 'departments': deps, 'recent_activities': recent,
        });
      }
      if (kind == 'hr') {
        return MockOut({
          'total_employees': users.length, 'active_employees': activeEmp,
          'schedules_today': rows.length,
          'draft_schedules': schedules.where((s) => s['status'] == 'draft' && !(s['work_date'] as DateTime).isBefore(today)).length,
          'pending_leaves': leaves.where((l) => l['status'] == 'pending').length,
          'attendance': att,
        });
      }
      if (kind == 'supervisor') {
        final canApprove = (c.u['permissions'] as List).contains('leave.approve');
        return MockOut({
          'team_count': sc.length, 'present_today': st['present']! + st['late']!, 'late_today': st['late'],
          'active_tasks': liveAsg.length, 'pending_task_reviews': liveAsg.where((a) => a['status'] == 'submitted').length,
          'can_approve_leave': canApprove,
          'pending_leave_approvals': canApprove ? leaves.where((l) => l['status'] == 'pending' && sc.contains(l['employee_id'])).length : 0,
          'attendance': att,
        });
      }
      // employee
      final mine = assignments.where((a) => a['employee_id'] == c.u['id'] && a['status'] != 'approved').toList();
      _M? next;
      DateTime? nd;
      for (final a in mine) {
        final t = byId(tasks, a['task_id']);
        final d = t['due_at'] as DateTime?;
        if (d != null && (nd == null || d.isBefore(nd))) {
          nd = d;
          next = {'task_id': t['id'], 'title': t['title'], 'due_at': _t(d)};
        }
      }
      final myLeaves = leaves.where((l) => l['employee_id'] == c.u['id']);
      final myRev = reviews.where((r) => r['employee_id'] == c.u['id']).toList()
        ..sort((a, b) => (b['period_end'] as DateTime).compareTo(a['period_end'] as DateTime));
      final past = schedules.where((s) => s['employee_id'] == c.u['id'] && s['status'] == 'completed').map(attRow).toList();
      final ok = past.where((r) => r['status'] == 'present' || r['status'] == 'late' || r['status'] == 'corrected').length;
      return MockOut({
        'active_tasks': mine.length,
        'revision_tasks': mine.where((a) => a['status'] == 'revision_requested').length,
        'next_deadline': next,
        'leave': {
          'pending': myLeaves.where((l) => l['status'] == 'pending').length,
          'approved': myLeaves.where((l) => l['status'] == 'approved').length,
          'rejected': myLeaves.where((l) => l['status'] == 'rejected').length,
        },
        'performance': myRev.isEmpty ? null : {'total_score': myRev.first['total_score'], 'period_end': _iso(myRev.first['period_end'] as DateTime)},
        'attendance_rate': past.isEmpty ? null : (ok * 100 / past.length).round(),
      });
    });

    // ================= PERFORMANCE =================
    on('GET', '/performance/criteria', (c) => MockOut(criteria));
    on('GET', '/performance/reviews', (c) {
      final sc = scope(c.u);
      var l = reviews.where((r) => sc.contains(r['employee_id'])).toList()
        ..sort((a, b) => (b['period_end'] as DateTime).compareTo(a['period_end'] as DateTime));
      return paged(l, c, reviewJson);
    });
    on('POST', '/performance/reviews', (c) {
      need(c, ['owner', 'hr', 'supervisor']);
      final b = c.body, errs = <String, List<String>>{};
      final e = byId(users, b['employee_id']);
      if (e.isEmpty) {
        errs['employee_id'] = ['Karyawan wajib dipilih.'];
      } else if (!scope(c.u).contains(e['id']) || e['id'] == c.u['id']) {
        throw MockFail(403, 'Anda hanya dapat menilai anggota tim Anda.');
      }
      final ps = _parseDate(b['period_start']), pe = _parseDate(b['period_end']);
      if (ps == null) errs['period_start'] = ['Awal periode wajib diisi.'];
      if (pe == null) errs['period_end'] = ['Akhir periode wajib diisi.'];
      if (ps != null && pe != null && pe.isBefore(ps)) errs['period_end'] = ['Akhir periode tidak boleh sebelum awal periode.'];
      final scores = <int, double>{};
      for (final it in asList(b['items'])) {
        final m = asMap(it);
        final s = double.tryParse('${m['score']}');
        if (s == null || s < 0 || s > 100) {
          errs['items'] = ['Nilai setiap kriteria harus antara 0 dan 100.'];
        } else {
          scores[_i(m['criteria_id'])!] = s;
        }
      }
      if (errs['items'] == null && criteria.any((cr) => !scores.containsKey(cr['id']))) {
        errs['items'] = ['Semua kriteria wajib dinilai.'];
      }
      if (errs.isNotEmpty) invalid(errs);
      final r = <String, dynamic>{
        'id': nid(), 'employee_id': e['id'], 'reviewer_id': c.u['id'], 'period_start': _day(ps!), 'period_end': _day(pe!),
        'total_score': reviewTotal(scores), 'comments': asStr(b['comments']).trim(), 'scores': scores, 'created_at': DateTime.now(),
      };
      reviews.add(r);
      notify(e['id'], 'performance', 'Evaluasi kinerja baru', 'Review periode ${_dmy(ps)} – ${_dmy(pe)} tersedia.', '/performance');
      audit(c.u, 'performance.review', 'performance_review', r['id']);
      return MockOut(reviewJson(r), status: 201, message: 'Review kinerja disimpan');
    });

    // ================= AUDIT LOG =================
    on('GET', '/audit-logs', (c) {
      need(c, ['owner', 'hr']);
      final l = audits.toList()..sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
      return paged(l, c, (a) => {
            'id': a['id'], 'actor': refOf(byId(users, a['actor_id'])), 'action': a['action'],
            'subject_type': a['subject_type'], 'subject_id': a['subject_id'],
            'ip_address': a['ip_address'], 'created_at': _t(a['created_at']),
          });
    });

    // ================= REPORTS =================
    on('GET', r'/reports/(attendance|schedules|tasks|leave|performance)', (c) {
      need(c, ['owner', 'hr', 'supervisor']);
      final kind = c.g[0];
      final sc = scope(c.u);
      final now = DateTime.now(), today = _day(now);
      final from = _day(_parseDate(c.q['from']) ?? today.subtract(Duration(days: kind == 'schedules' ? 7 : 30)));
      final to = _day(_parseDate(c.q['to']) ?? today.add(Duration(days: kind == 'schedules' ? 14 : 0)));
      final dep = c.qi('department_id'), loc = c.qi('location_id'), emp = c.qi('employee_id');
      final status = c.q['status'] ?? '';
      bool inScope(int e) => sc.contains(e) && (emp == null || e == emp) && (dep == null || byId(users, e)['department_id'] == dep);
      bool inRange(DateTime d) => !d.isBefore(from) && !d.isAfter(to);

      List<String> columns;
      List<List<String>> rows;
      List<_M> summary;
      List<_M> chart;
      String chartType = 'donut';
      _M kv(String l, dynamic v) => {'label': l, 'value': v};
      Map<String, int> count(Iterable<String> it) {
        final m = <String, int>{};
        for (final s in it) {
          m[s] = (m[s] ?? 0) + 1;
        }
        return m;
      }

      if (kind == 'attendance') {
        var l = schedules.where((s) => inScope(s['employee_id'] as int) && (s['status'] == 'published' || s['status'] == 'completed') &&
            inRange(s['work_date'] as DateTime) && (s['start_at'] as DateTime).isBefore(now) && (loc == null || s['location_id'] == loc)).toList();
        var rs = l.map(attRow).toList();
        if (status.isNotEmpty) rs = rs.where((r) => r['status'] == status).toList();
        rs.sort((a, b) => ((b['schedule'] as _M)['start_at'] as String).compareTo((a['schedule'] as _M)['start_at'] as String));
        columns = ['Karyawan', 'Tanggal', 'Shift', 'Masuk', 'Pulang', 'Status'];
        rows = rs.map((r) {
          final s = r['schedule'] as _M;
          return [
            (r['employee'] as _M)['name'] as String, _dmy(DateTime.parse(s['work_date'] as String)), (s['shift'] as _M)['name'] as String,
            r['check_in_at'] == null ? '-' : _hm(DateTime.parse(r['check_in_at'] as String)),
            r['check_out_at'] == null ? '-' : _hm(DateTime.parse(r['check_out_at'] as String)), _cap(r['status'] as String),
          ];
        }).toList();
        final cnt = count(rs.map((r) => r['status'] as String));
        summary = [kv('Total jadwal', rs.length), kv('Tepat waktu', (cnt['present'] ?? 0) + (cnt['corrected'] ?? 0)), kv('Terlambat', cnt['late'] ?? 0), kv('Tidak hadir', cnt['absent'] ?? 0)];
        chart = [kv('Tepat waktu', (cnt['present'] ?? 0) + (cnt['corrected'] ?? 0)), kv('Terlambat', cnt['late'] ?? 0), kv('Tidak hadir', cnt['absent'] ?? 0), kv('Tidak lengkap', cnt['incomplete'] ?? 0)];
      } else if (kind == 'schedules') {
        var l = schedules.where((s) => inScope(s['employee_id'] as int) && inRange(s['work_date'] as DateTime) && (loc == null || s['location_id'] == loc) && (status.isEmpty || s['status'] == status)).toList()
          ..sort((a, b) => (a['start_at'] as DateTime).compareTo(b['start_at'] as DateTime));
        columns = ['Karyawan', 'Tanggal', 'Shift', 'Lokasi', 'Jam', 'Status'];
        rows = l.map((s) => [byId(users, s['employee_id'])['name'] as String, _dmy(s['work_date'] as DateTime), byId(shifts, s['shift_id'])['name'] as String,
              byId(locations, s['location_id'])['name'] as String, '${_hm(s['start_at'] as DateTime)}–${_hm(s['end_at'] as DateTime)}', _cap(s['status'] as String)]).toList();
        final cnt = count(l.map((s) => s['status'] as String));
        chartType = 'bar';
        summary = [kv('Total jadwal', l.length), kv('Published', cnt['published'] ?? 0), kv('Draft', cnt['draft'] ?? 0), kv('Cancelled', cnt['cancelled'] ?? 0)];
        chart = cnt.entries.map((e) => kv(_cap(e.key), e.value)).toList();
      } else if (kind == 'tasks') {
        var l = assignments.where((a) => inScope(a['employee_id'] as int) && (status.isEmpty || a['status'] == status)).toList();
        columns = ['Tugas', 'Karyawan', 'Prioritas', 'Deadline', 'Status'];
        rows = l.map((a) {
          final t = byId(tasks, a['task_id']);
          final d = t['due_at'] as DateTime?;
          return [t['title'] as String, byId(users, a['employee_id'])['name'] as String, _cap(t['priority'] as String), d == null ? '-' : '${_dmy(d)} ${_hm(d)}', _cap(a['status'] as String)];
        }).toList();
        final cnt = count(l.map((a) => a['status'] as String));
        summary = [kv('Total penugasan', l.length), kv('Disetujui', cnt['approved'] ?? 0), kv('Menunggu review', cnt['submitted'] ?? 0), kv('Berjalan', (cnt['in_progress'] ?? 0) + (cnt['todo'] ?? 0))];
        chart = cnt.entries.map((e) => kv(_cap(e.key), e.value)).toList();
      } else if (kind == 'leave') {
        var l = leaves.where((x) => inScope(x['employee_id'] as int) && (status.isEmpty || x['status'] == status)).toList()
          ..sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
        columns = ['Karyawan', 'Jenis', 'Periode', 'Hari', 'Status'];
        rows = l.map((x) => [byId(users, x['employee_id'])['name'] as String, byId(leaveTypes, x['leave_type_id'])['name'] as String,
              '${_dmy(x['start_date'] as DateTime)} – ${_dmy(x['end_date'] as DateTime)}',
              '${(x['end_date'] as DateTime).difference(x['start_date'] as DateTime).inDays + 1}', _cap(x['status'] as String)]).toList();
        final cnt = count(l.map((x) => x['status'] as String));
        chartType = 'bar';
        summary = [kv('Total pengajuan', l.length), kv('Pending', cnt['pending'] ?? 0), kv('Approved', cnt['approved'] ?? 0), kv('Rejected', cnt['rejected'] ?? 0)];
        chart = cnt.entries.map((e) => kv(_cap(e.key), e.value)).toList();
      } else {
        var l = reviews.where((r) => inScope(r['employee_id'] as int)).toList();
        columns = ['Karyawan', 'Periode', 'Skor', 'Penilai'];
        rows = l.map((r) => [byId(users, r['employee_id'])['name'] as String, '${_dmy(r['period_start'] as DateTime)} – ${_dmy(r['period_end'] as DateTime)}',
              (r['total_score'] as num).toStringAsFixed(1), byId(users, r['reviewer_id'])['name'] as String]).toList();
        final avg = l.isEmpty ? 0.0 : l.map((r) => (r['total_score'] as num).toDouble()).reduce((a, b) => a + b) / l.length;
        chartType = 'bar';
        summary = [kv('Total review', l.length), kv('Rata-rata skor', avg.toStringAsFixed(1))];
        chart = l.map((r) => kv((byId(users, r['employee_id'])['name'] as String).split(' ').first, (r['total_score'] as num).round())).toList();
      }
      final p = math.max(1, c.qi('page') ?? 1), pp = c.qi('per_page') ?? 10;
      final last = math.max(1, (rows.length / pp).ceil());
      return MockOut({
        'summary': summary, 'chart': {'type': chartType, 'items': chart}, 'columns': columns,
        'rows': rows.skip((p - 1) * pp).take(pp).toList(),
      }, meta: {'page': p, 'per_page': pp, 'total': rows.length, 'last_page': last});
    });
  }
}
