part of 'mock_server.dart';

extension MockSeed on MockServer {
  void seed() {
    final now = DateTime.now();
    final today = _day(now);
    DateTime at(DateTime d, int h, int m) => DateTime(d.year, d.month, d.day, h, m);
    final minute = DateTime(now.year, now.month, now.day, now.hour, now.minute);

    departments.addAll([
      {'id': 1, 'name': 'Store Operations', 'description': 'Operasional outlet dan kasir', 'is_active': true},
      {'id': 2, 'name': 'Warehouse', 'description': 'Gudang dan logistik', 'is_active': true},
      {'id': 3, 'name': 'Customer Service', 'description': 'Layanan pelanggan', 'is_active': true},
      {'id': 4, 'name': 'Administration', 'description': 'HR dan administrasi', 'is_active': true},
    ]);
    positions.addAll([
      {'id': 1, 'name': 'Owner', 'description': 'Pemilik usaha', 'is_active': true},
      {'id': 2, 'name': 'HR Officer', 'description': 'Administrasi tenaga kerja', 'is_active': true},
      {'id': 3, 'name': 'Supervisor', 'description': 'Pengawas tim operasional', 'is_active': true},
      {'id': 4, 'name': 'Cashier', 'description': 'Kasir outlet', 'is_active': true},
      {'id': 5, 'name': 'Barista', 'description': 'Pembuat minuman', 'is_active': true},
      {'id': 6, 'name': 'Warehouse Staff', 'description': 'Staf gudang', 'is_active': true},
    ]);
    locations.addAll([
      {'id': 1, 'name': 'Outlet Tunjungan Plaza', 'address': 'Jl. Basuki Rahmat No. 8-12, Surabaya',
       'latitude': -7.2622, 'longitude': 112.7402, 'attendance_radius_m': 100, 'is_active': true},
      {'id': 2, 'name': 'Gudang Rungkut', 'address': 'Jl. Rungkut Industri III, Surabaya',
       'latitude': -7.3345, 'longitude': 112.7660, 'attendance_radius_m': 150, 'is_active': true},
      {'id': 3, 'name': 'Outlet Pakuwon Mall', 'address': 'Jl. Puncak Indah Lontar No. 2, Surabaya',
       'latitude': -7.2897, 'longitude': 112.6733, 'attendance_radius_m': 120, 'is_active': false},
    ]);
    shifts.addAll([
      {'id': 1, 'name': 'Morning', 'start_time': '08:00', 'end_time': '16:00',
       'break_duration_minutes': 60, 'grace_period_minutes': 15, 'is_active': true},
      {'id': 2, 'name': 'Afternoon', 'start_time': '14:00', 'end_time': '22:00',
       'break_duration_minutes': 60, 'grace_period_minutes': 15, 'is_active': true},
      {'id': 3, 'name': 'Night', 'start_time': '22:00', 'end_time': '06:00',
       'break_duration_minutes': 45, 'grace_period_minutes': 10, 'is_active': true},
    ]);
    leaveTypes.addAll([
      {'id': 1, 'name': 'Cuti Tahunan', 'requires_attachment': false},
      {'id': 2, 'name': 'Izin', 'requires_attachment': false},
      {'id': 3, 'name': 'Sakit', 'requires_attachment': true},
      {'id': 4, 'name': 'Keperluan Pribadi', 'requires_attachment': false},
    ]);
    // Konfigurasi kriteria penilaian = data server (tabel performance_criteria).
    // Bobot di sini hanya data contoh; aplikasi tidak meng-hardcode rumus apa pun.
    criteria.addAll([
      {'id': 1, 'name': 'Kehadiran', 'weight': 30},
      {'id': 2, 'name': 'Ketepatan Waktu', 'weight': 20},
      {'id': 3, 'name': 'Penyelesaian Tugas', 'weight': 30},
      {'id': 4, 'name': 'Penilaian Supervisor', 'weight': 20},
    ]);

    void u(int id, String name, String email, String role, String code, int dept, int pos, int loc, int? sup,
        {bool active = true, List<String> perms = const []}) {
      users.add({
        'id': id, 'name': name, 'email': email, 'password': 'password123',
        'phone': '0812300000${id.toString().padLeft(2, '0')}', 'role': role, 'is_active': active,
        'code': code, 'department_id': dept, 'position_id': pos, 'location_id': loc,
        'supervisor_id': sup, 'join_date': DateTime(2024, (id % 12) + 1, 5), 'permissions': perms,
      });
    }

    u(1, 'Budi Santoso', 'owner@crewsync.id', 'owner', 'EMP-001', 4, 1, 1, null, perms: ['leave.approve']);
    u(2, 'Sari Wulandari', 'hr@crewsync.id', 'hr', 'EMP-002', 4, 2, 1, null, perms: ['leave.approve']);
    u(3, 'Rizky Pratama', 'supervisor@crewsync.id', 'supervisor', 'EMP-003', 1, 3, 1, null, perms: ['leave.approve']);
    u(4, 'Agus Setiawan', 'agus@crewsync.id', 'supervisor', 'EMP-004', 2, 3, 2, null);
    u(5, 'Dewi Lestari', 'employee@crewsync.id', 'employee', 'EMP-005', 1, 4, 1, 3);
    u(6, 'Andi Wijaya', 'andi@crewsync.id', 'employee', 'EMP-006', 1, 5, 1, 3);
    u(7, 'Maya Anggraini', 'maya@crewsync.id', 'employee', 'EMP-007', 1, 4, 1, 3);
    u(8, 'Fajar Nugroho', 'fajar@crewsync.id', 'employee', 'EMP-008', 2, 6, 2, 4);
    u(9, 'Putri Rahayu', 'putri@crewsync.id', 'employee', 'EMP-009', 3, 4, 1, 3);
    u(10, 'Hendra Gunawan', 'hendra@crewsync.id', 'employee', 'EMP-010', 2, 6, 2, 4, active: false);

    void addAtt(int sid, int e, DateTime ci, DateTime? co, String status) {
      attendance.add({
        'id': nid(), 'schedule_id': sid, 'employee_id': e, 'check_in_at': ci, 'check_out_at': co,
        'status': status, 'check_in_distance_m': 8.0 + (e % 5) * 6,
        'check_in_accuracy_m': 9.0 + (e % 4) * 3.5, 'check_out_accuracy_m': co == null ? null : 11.0 + (e % 3) * 4.0,
        'notes': null,
      });
    }

    // ---- jadwal & absensi ----
    final todayOffsets = {5: -10, 6: -180, 7: -120, 8: -240, 9: 90};
    for (var d = -6; d <= 6; d++) {
      final day = today.add(Duration(days: d));
      for (final e in [5, 6, 7, 8, 9]) {
        if (d != 0 && (e + d) % 7 == 0) continue;
        final emp = users.firstWhere((x) => x['id'] == e);
        var sh = shifts[((e + d) % 3 + 3) % 3];
        DateTime st = at(day, int.parse((sh['start_time'] as String).substring(0, 2)), 0);
        DateTime en = at(day, int.parse((sh['end_time'] as String).substring(0, 2)), 0);
        if (d == 0) {
          sh = shifts[0];
          st = minute.add(Duration(minutes: todayOffsets[e]!));
          en = st.add(const Duration(hours: 8));
        } else if (!en.isAfter(st)) {
          en = en.add(const Duration(days: 1));
        }
        final status = d < 0 ? 'completed' : (d <= 3 ? 'published' : 'draft');
        final sid = nid();
        schedules.add({
          'id': sid, 'employee_id': e, 'shift_id': sh['id'], 'location_id': emp['location_id'],
          'work_date': day, 'start_at': st, 'end_at': en, 'status': status,
          'published_at': status == 'draft' ? null : today.subtract(const Duration(days: 8)),
          'created_by': 2, 'notes': null,
        });
        histories.add({'id': nid(), 'schedule_id': sid, 'changed_by': 2, 'action': 'created',
          'reason': null, 'created_at': today.subtract(const Duration(days: 9))});
        if (status != 'draft') {
          histories.add({'id': nid(), 'schedule_id': sid, 'changed_by': 2, 'action': 'published',
            'reason': null, 'created_at': today.subtract(const Duration(days: 8))});
        }
        if (d < 0) {
          final k = (e * 3 + d.abs()) % 9;
          if (k != 0) {
            final late = k == 1 || k == 2;
            addAtt(sid, e, st.add(Duration(minutes: late ? 22 : -4)),
                k == 3 ? null : en.add(const Duration(minutes: 3)), late ? 'late' : 'present');
          }
        } else if (d == 0) {
          if (e == 6) addAtt(sid, e, st.add(const Duration(minutes: 2)), null, 'present');
          if (e == 7) addAtt(sid, e, st.add(const Duration(minutes: 25)), null, 'late');
          if (e == 8) addAtt(sid, e, st.add(const Duration(minutes: 1)), null, 'present');
        }
      }
    }

    // ---- koreksi absensi (contoh pengajuan karyawan menunggu review HR) ----
    final corrAtt = attendance.where((a) => a['employee_id'] == 5 && a['check_out_at'] == null).firstOrNull ??
        attendance.where((a) => a['employee_id'] == 5).firstOrNull;
    if (corrAtt != null) {
      final cs = byId(schedules, corrAtt['schedule_id']);
      corrections.add({
        'id': nid(), 'attendance_id': corrAtt['id'], 'employee_id': corrAtt['employee_id'],
        'reason': 'Lupa melakukan check-out karena shift berakhir lebih lambat dari jadwal.',
        'requested_check_in_at': null,
        'requested_check_out_at': (cs['end_at'] as DateTime).add(const Duration(minutes: 8)),
        'status': 'pending', 'reviewed_by': null, 'reviewed_at': null, 'review_note': null,
        'created_at': now.subtract(const Duration(hours: 20)),
      });
    }

    // ---- tugas ----
    int task(String title, String desc, String pr, DateTime due, int loc, int by) {
      final id = nid();
      tasks.add({'id': id, 'title': title, 'description': desc, 'priority': pr, 'due_at': due,
        'location_id': loc, 'created_by': by, 'created_at': now.subtract(const Duration(days: 1))});
      return id;
    }

    int asg(int tid, int emp, String st,
        {DateTime? started, DateTime? submitted, String? subNote, String? revNote, DateTime? reviewed, int? reviewer}) {
      final id = nid();
      assignments.add({'id': id, 'task_id': tid, 'employee_id': emp, 'status': st, 'started_at': started,
        'submitted_at': submitted, 'submission_note': subNote, 'review_note': revNote,
        'reviewed_at': reviewed, 'reviewed_by': reviewer});
      return id;
    }

    final t1 = task('Rapikan display produk promo', 'Susun ulang rak depan sesuai planogram promo akhir tahun. Pastikan label harga terpasang dan produk menghadap depan.', 'high', now.add(const Duration(hours: 5)), 1, 3);
    asg(t1, 5, 'todo');
    asg(t1, 6, 'in_progress', started: now.subtract(const Duration(hours: 1)));
    final t2 = task('Stock opname rak minuman', 'Hitung stok rak minuman dingin dan catat selisihnya.', 'medium', now.add(const Duration(days: 1)), 1, 3);
    final a72 = asg(t2, 7, 'submitted', started: now.subtract(const Duration(hours: 6)), submitted: now.subtract(const Duration(hours: 2)), subNote: 'Selisih 2 botol, sudah dicatat di form.');
    attachments.add({'id': nid(), 'assignment_id': a72, 'original_name': 'bukti_stok.jpg', 'mime_type': 'image/jpeg', 'file_size': 482113, 'created_at': now});
    comments.add({'id': nid(), 'assignment_id': a72, 'user_id': 3, 'body': 'Terima kasih, saya cek dulu fotonya.', 'created_at': now.subtract(const Duration(hours: 1))});
    asg(t2, 5, 'in_progress', started: now.subtract(const Duration(minutes: 40)));
    final t3 = task('Cek kebersihan area kasir', 'Bersihkan meja kasir, mesin EDC, dan area antrean.', 'low', now.subtract(const Duration(days: 1)), 1, 3);
    asg(t3, 5, 'approved', started: now.subtract(const Duration(days: 2)), submitted: now.subtract(const Duration(days: 1, hours: 3)), reviewed: now.subtract(const Duration(days: 1)), reviewer: 3, subNote: 'Sudah dibersihkan.');
    asg(t3, 9, 'revision_requested', started: now.subtract(const Duration(days: 2)), submitted: now.subtract(const Duration(days: 1, hours: 2)), reviewed: now.subtract(const Duration(hours: 20)), reviewer: 3, subNote: 'Selesai.', revNote: 'Foto belum menunjukkan area antrean. Mohon kirim ulang dengan foto lengkap.');
    final t4 = task('Inventarisasi gudang blok B', 'Cocokkan barang di blok B dengan data sistem.', 'urgent', now.add(const Duration(days: 2)), 2, 4);
    asg(t4, 8, 'in_progress', started: now.subtract(const Duration(hours: 3)));

    // ---- cuti ----
    void lv(int emp, int type, int from, int to, String reason, String st, {int? rev, String? note}) {
      leaves.add({'id': nid(), 'employee_id': emp, 'leave_type_id': type,
        'start_date': today.add(Duration(days: from)), 'end_date': today.add(Duration(days: to)),
        'reason': reason, 'status': st, 'attachment_name': type == 3 ? 'surat_dokter.jpg' : null,
        'reviewed_by': rev, 'reviewed_at': rev == null ? null : now.subtract(const Duration(days: 1)),
        'review_note': note, 'created_at': now.subtract(Duration(days: from < 0 ? 20 : 2))});
    }

    lv(5, 1, 8, 10, 'Acara keluarga di luar kota.', 'pending');
    lv(5, 3, -25, -24, 'Demam dan flu.', 'approved', rev: 3);
    lv(6, 2, 3, 3, 'Mengurus perpanjangan SIM.', 'pending');
    lv(7, 1, 14, 16, 'Liburan akhir tahun.', 'approved', rev: 3, note: 'Disetujui, selamat berlibur.');
    lv(8, 4, 2, 2, 'Keperluan keluarga mendadak.', 'rejected', rev: 2, note: 'Stok opname gudang dijadwalkan di hari tersebut.');
    lv(9, 2, 1, 1, 'Keperluan pribadi mendesak.', 'pending');

    // ---- notifikasi ----
    notify(5, 'schedule', 'Jadwal baru dipublikasikan', 'Jadwal minggu ini sudah tersedia. Cek jadwal Anda.', '/schedules');
    notify(5, 'task', 'Tugas baru', 'Rapikan display produk promo — deadline hari ini.', '/tasks/${tasks[0]['id']}');
    notify(5, 'leave', 'Pengajuan sakit disetujui', 'Pengajuan Sakit Anda telah disetujui.', '/leave');
    notify(3, 'task', 'Tugas menunggu review', 'Maya Anggraini mengirim "Stock opname rak minuman".', '/tasks/${tasks[1]['id']}');
    notify(3, 'leave', 'Pengajuan izin baru', 'Andi Wijaya mengajukan Izin.', '/leave');
    notify(2, 'leave', 'Pengajuan cuti baru', 'Dewi Lestari mengajukan Cuti Tahunan.', '/leave');
    notify(1, 'schedule', 'Jadwal dipublikasikan', 'HR mempublikasikan jadwal minggu ini.', '/schedules');

    // ---- koreksi absensi ----
    // Employee 5 punya riwayat absensi yang perlu koreksi
    final attToCorrect = attendance.where((a) => byId(schedules, a['schedule_id'])['employee_id'] == 5).firstOrNull;
    if (attToCorrect != null) {
      corrections.add({
        'id': nid(), 'attendance_id': attToCorrect['id'], 'employee_id': 5,
        'fix_check_in': true, 'fix_check_out': false,
        'proposed_check_in': (attToCorrect['check_in_at'] as DateTime).subtract(const Duration(minutes: 5)),
        'proposed_check_out': null, 'reason': 'GPS perangkat tertunda saat check-in.',
        'status': 'pending', 'reviewed_by': null, 'reviewed_at': null, 'review_note': null,
        'created_at': now.subtract(const Duration(hours: 8)),
      });
    }

    // ---- review kinerja ----
    final scores = {1: 92.0, 2: 88.0, 3: 85.0, 4: 90.0};
    reviews.add({
      'id': nid(), 'employee_id': 5, 'reviewer_id': 3,
      'period_start': DateTime(today.year, today.month - 1, 1),
      'period_end': DateTime(today.year, today.month, 0),
      'total_score': reviewTotal(scores), 'comments': 'Konsisten dan bertanggung jawab. Pertahankan.',
      'scores': scores, 'created_at': now.subtract(const Duration(days: 5)),
    });
    reviews.add({
      'id': nid(), 'employee_id': 7, 'reviewer_id': 3,
      'period_start': DateTime(today.year, today.month - 2, 1),
      'period_end': DateTime(today.year, today.month - 1, 0),
      'total_score': reviewTotal({1: 85.0, 2: 90.0, 3: 88.0, 4: 87.0}),
      'comments': 'Kerja tim yang baik. Tingkatkan inisiatif.',
      'scores': {1: 85.0, 2: 90.0, 3: 88.0, 4: 87.0}, 'created_at': now.subtract(const Duration(days: 40)),
    });

    // ---- audit log ----
    void au(int actor, String action, String type, int id, int hoursAgo) {
      audits.add({'id': nid(), 'actor_id': actor, 'action': action, 'subject_type': type, 'subject_id': id,
        'ip_address': '10.0.2.16', 'created_at': now.subtract(Duration(hours: hoursAgo))});
    }

    au(2, 'schedule.publish', 'schedule', 1, 30);
    au(2, 'employee.create', 'employee', 9, 52);
    au(3, 'task.create', 'task', t1, 26);
    au(3, 'task.approve', 'task_assignment', 1, 22);
    au(2, 'leave.approve', 'leave_request', 1, 18);
    au(1, 'auth.login', 'user', 1, 3);
  }
}
