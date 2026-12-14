-- =====================================================================
-- CrewSync — Seed Data Demo
-- Semua tanggal relatif terhadap CURDATE() agar demo selalu relevan.
-- Password seluruh akun: password123 (bcrypt)
--
-- Jalankan:  mysql -u root crewsync_db < 02_seed.sql
-- =====================================================================

USE crewsync_db;
SET NAMES utf8mb4;
SET time_zone = '+07:00';

-- ---------------------------------------------------------------------
-- Master data
-- ---------------------------------------------------------------------
INSERT INTO departments (id, name, description) VALUES
  (1, 'Store Operations',  'Operasional outlet dan kasir'),
  (2, 'Warehouse',         'Gudang dan logistik'),
  (3, 'Customer Service',  'Layanan pelanggan'),
  (4, 'Administration',    'HR dan administrasi');

INSERT INTO positions (id, name, description) VALUES
  (1, 'Owner',          'Pemilik usaha'),
  (2, 'HR Officer',     'Administrasi tenaga kerja'),
  (3, 'Supervisor',     'Pengawas tim operasional'),
  (4, 'Cashier',        'Kasir outlet'),
  (5, 'Barista',        'Pembuat minuman'),
  (6, 'Warehouse Staff', 'Staf gudang');

INSERT INTO work_locations (id, name, address, latitude, longitude, attendance_radius_m, is_active) VALUES
  (1, 'Outlet Tunjungan Plaza', 'Jl. Basuki Rahmat No. 8-12, Surabaya', -7.2622000, 112.7402000, 100, 1),
  (2, 'Gudang Rungkut',         'Jl. Rungkut Industri III, Surabaya',   -7.3345000, 112.7660000, 150, 1),
  (3, 'Outlet Pakuwon Mall',    'Jl. Puncak Indah Lontar No. 2, Surabaya', -7.2897000, 112.6733000, 120, 0);

INSERT INTO shifts (id, name, start_time, end_time, break_duration_minutes, grace_period_minutes) VALUES
  (1, 'Morning',   '08:00:00', '16:00:00', 60, 15),
  (2, 'Afternoon', '14:00:00', '22:00:00', 60, 15),
  (3, 'Night',     '22:00:00', '06:00:00', 45, 10);

INSERT INTO leave_types (id, name, requires_attachment) VALUES
  (1, 'Cuti Tahunan',      0),
  (2, 'Izin',              0),
  (3, 'Sakit',             1),
  (4, 'Keperluan Pribadi', 0);

INSERT INTO performance_criteria (id, name, weight) VALUES
  (1, 'Kehadiran',            30.00),
  (2, 'Ketepatan Waktu',      20.00),
  (3, 'Penyelesaian Tugas',   30.00),
  (4, 'Penilaian Supervisor', 20.00);

-- ---------------------------------------------------------------------
-- Users (akun login = profil karyawan)
-- ---------------------------------------------------------------------
INSERT INTO users
  (id, employee_code, name, email, password, phone, role, is_active, join_date,
   department_id, position_id, work_location_id, supervisor_id)
VALUES
  (1,  'EMP-001', 'Budi Santoso',   'owner@crewsync.id',      '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000001', 'owner',      1, '2024-02-05', 4, 1, 1, NULL),
  (2,  'EMP-002', 'Sari Wulandari', 'hr@crewsync.id',         '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000002', 'hr',         1, '2024-03-05', 4, 2, 1, NULL),
  (3,  'EMP-003', 'Rizky Pratama',  'supervisor@crewsync.id', '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000003', 'supervisor', 1, '2024-04-05', 1, 3, 1, NULL),
  (4,  'EMP-004', 'Agus Setiawan',  'agus@crewsync.id',       '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000004', 'supervisor', 1, '2024-05-05', 2, 3, 2, NULL),
  (5,  'EMP-005', 'Dewi Lestari',   'employee@crewsync.id',   '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000005', 'employee',   1, '2024-06-05', 1, 4, 1, 3),
  (6,  'EMP-006', 'Andi Wijaya',    'andi@crewsync.id',       '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000006', 'employee',   1, '2024-07-05', 1, 5, 1, 3),
  (7,  'EMP-007', 'Maya Anggraini', 'maya@crewsync.id',       '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000007', 'employee',   1, '2024-08-05', 1, 4, 1, 3),
  (8,  'EMP-008', 'Fajar Nugroho',  'fajar@crewsync.id',      '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000008', 'employee',   1, '2024-09-05', 2, 6, 2, 4),
  (9,  'EMP-009', 'Putri Rahayu',   'putri@crewsync.id',      '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000009', 'employee',   1, '2024-10-05', 3, 4, 1, 3),
  (10, 'EMP-010', 'Hendra Gunawan', 'hendra@crewsync.id',     '$2y$10$E39lYb9ws8gDBTvXQFLIsOh2RN2JZGgLDqnrj.q.nkb1e6MyAXMcK', '081230000010', 'employee',   0, '2024-11-05', 2, 6, 2, 4);

-- ---------------------------------------------------------------------
-- Permissions
-- ---------------------------------------------------------------------
INSERT INTO permissions (id, name, label) VALUES
  (1, 'leave.approve',    'Menyetujui cuti & koreksi absensi'),
  (2, 'employee.manage',  'Mengelola data karyawan'),
  (3, 'schedule.manage',  'Mengelola jadwal shift'),
  (4, 'task.manage',      'Membuat dan menilai tugas'),
  (5, 'reports.view',     'Melihat laporan'),
  (6, 'audit.view',       'Melihat audit log');

INSERT INTO user_permissions (user_id, permission_id) VALUES
  -- owner: semua akses
  (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (1, 6),
  -- hr
  (2, 1), (2, 2), (2, 3), (2, 4), (2, 5), (2, 6),
  -- supervisor outlet (boleh approve cuti)
  (3, 1), (3, 4), (3, 5),
  -- supervisor gudang (tidak boleh approve)
  (4, 4), (4, 5);

-- ---------------------------------------------------------------------
-- Jadwal: 13 hari (−6 s/d +6), 5 karyawan, rotasi 3 shift
-- Aturan sama dengan mock: skip jika (employee + offset) % 7 = 0
-- ---------------------------------------------------------------------
INSERT INTO schedules
  (employee_id, shift_id, work_location_id, work_date, start_at, end_at,
   status, published_at, created_by, notes)
SELECT
  e.id,
  sh.id,
  e.work_location_id,
  DATE_ADD(CURDATE(), INTERVAL d.off DAY),
  TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL d.off DAY), sh.start_time),
  CASE
    WHEN sh.end_time > sh.start_time
      THEN TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL d.off DAY), sh.end_time)
    ELSE TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL (d.off + 1) DAY), sh.end_time)
  END,
  CASE WHEN d.off < 0 THEN 'completed' WHEN d.off <= 3 THEN 'published' ELSE 'draft' END,
  CASE WHEN d.off <= 3 THEN DATE_SUB(NOW(), INTERVAL 8 DAY) ELSE NULL END,
  2,
  NULL
FROM (
  SELECT CAST(-6 AS SIGNED) AS off UNION ALL SELECT CAST(-5 AS SIGNED) UNION ALL
  SELECT CAST(-4 AS SIGNED) UNION ALL SELECT CAST(-3 AS SIGNED) UNION ALL
  SELECT CAST(-2 AS SIGNED) UNION ALL SELECT CAST(-1 AS SIGNED) UNION ALL
  SELECT CAST(1 AS SIGNED)  UNION ALL SELECT CAST(2 AS SIGNED)  UNION ALL
  SELECT CAST(3 AS SIGNED)  UNION ALL SELECT CAST(4 AS SIGNED)  UNION ALL
  SELECT CAST(5 AS SIGNED)  UNION ALL SELECT CAST(6 AS SIGNED)
) d
JOIN users e ON e.id BETWEEN 5 AND 9
JOIN shifts sh ON sh.id = ((((CAST(e.id AS SIGNED) + d.off) % 3) + 3) % 3) + 1
WHERE (CAST(e.id AS SIGNED) + d.off) % 7 <> 0;

-- Jadwal hari ini (shift Morning, jam dibuat relatif terhadap sekarang)
INSERT INTO schedules
  (employee_id, shift_id, work_location_id, work_date, start_at, end_at,
   status, published_at, created_by, notes)
SELECT
  x.employee_id, 1, u.work_location_id, CURDATE(),
  DATE_ADD(NOW(), INTERVAL x.offset_min MINUTE),
  DATE_ADD(DATE_ADD(NOW(), INTERVAL x.offset_min MINUTE), INTERVAL 8 HOUR),
  'published', DATE_SUB(NOW(), INTERVAL 8 DAY), 2, NULL
FROM (
  SELECT 5 AS employee_id, -10 AS offset_min UNION ALL
  SELECT 6, -180 UNION ALL
  SELECT 7, -120 UNION ALL
  SELECT 8, -240 UNION ALL
  SELECT 9,   90
) x
JOIN users u ON u.id = x.employee_id;

-- Riwayat perubahan jadwal
INSERT INTO schedule_histories (schedule_id, changed_by, action, created_at)
SELECT id, 2, 'created', DATE_SUB(start_at, INTERVAL 9 DAY) FROM schedules;

INSERT INTO schedule_histories (schedule_id, changed_by, action, created_at)
SELECT id, 2, 'published', DATE_SUB(start_at, INTERVAL 8 DAY)
FROM schedules WHERE status <> 'draft';

-- ---------------------------------------------------------------------
-- Absensi (hari lampau, mengikuti pola mock)
-- ---------------------------------------------------------------------
CREATE TEMPORARY TABLE tmp_past_attendance AS
SELECT s.id           AS schedule_id,
       s.employee_id  AS employee_id,
       s.start_at     AS start_at,
       s.end_at       AS end_at,
       ((s.employee_id * 3 + DATEDIFF(CURDATE(), s.work_date)) % 9) AS k
FROM schedules s
WHERE s.status = 'completed' AND s.work_date < CURDATE();

INSERT INTO attendances
  (schedule_id, employee_id, check_in_at, check_out_at,
   check_in_lat, check_in_lng, check_out_lat, check_out_lng,
   check_in_distance_m, check_in_accuracy_m, check_out_accuracy_m, status, notes)
SELECT
  t.schedule_id,
  t.employee_id,
  DATE_ADD(t.start_at, INTERVAL CASE WHEN t.k IN (1, 2) THEN 22 ELSE -4 END MINUTE),
  CASE WHEN t.k = 3 THEN NULL ELSE DATE_ADD(t.end_at, INTERVAL 3 MINUTE) END,
  ROUND(wl.latitude + 0.0000500, 7),
  ROUND(wl.longitude + 0.0000500, 7),
  CASE WHEN t.k = 3 THEN NULL ELSE ROUND(wl.latitude + 0.0000400, 7) END,
  CASE WHEN t.k = 3 THEN NULL ELSE ROUND(wl.longitude + 0.0000400, 7) END,
  8 + (t.employee_id % 5) * 6.0,
  9 + (t.employee_id % 4) * 3.5,
  CASE WHEN t.k = 3 THEN NULL ELSE 11 + (t.employee_id % 3) * 4.0 END,
  CASE WHEN t.k IN (1, 2) THEN 'late' ELSE 'present' END,
  NULL
FROM tmp_past_attendance t
JOIN users u ON u.id = t.employee_id
JOIN work_locations wl ON wl.id = u.work_location_id
WHERE t.k <> 0;

DROP TEMPORARY TABLE tmp_past_attendance;

-- Absensi hari ini: Andi (present), Maya (late), Fajar (present, belum checkout)
INSERT INTO attendances
  (schedule_id, employee_id, check_in_at, check_out_at,
   check_in_lat, check_in_lng, check_in_distance_m, check_in_accuracy_m, status)
SELECT
  s.id,
  s.employee_id,
  DATE_ADD(s.start_at, INTERVAL CASE s.employee_id WHEN 7 THEN 25 ELSE 2 END MINUTE),
  NULL,
  ROUND(wl.latitude + 0.0000500, 7),
  ROUND(wl.longitude + 0.0000500, 7),
  8 + (s.employee_id % 5) * 6.0,
  9 + (s.employee_id % 4) * 3.5,
  CASE WHEN s.employee_id = 7 THEN 'late' ELSE 'present' END
FROM schedules s
JOIN users u ON u.id = s.employee_id
JOIN work_locations wl ON wl.id = u.work_location_id
WHERE s.work_date = CURDATE() AND s.employee_id IN (6, 7, 8);

-- ---------------------------------------------------------------------
-- Koreksi absensi (2 pengajuan pending)
-- ---------------------------------------------------------------------
-- Lupa check-out
INSERT INTO attendance_corrections
  (attendance_id, employee_id, fix_check_in, fix_check_out,
   requested_check_in_at, requested_check_out_at, reason, status, created_at)
SELECT a.id, a.employee_id, 0, 1, NULL, DATE_ADD(s.end_at, INTERVAL 8 MINUTE),
       'Lupa melakukan check-out karena shift berakhir lebih lambat dari jadwal.',
       'pending', DATE_SUB(NOW(), INTERVAL 20 HOUR)
FROM attendances a
JOIN schedules s ON s.id = a.schedule_id
WHERE a.employee_id = 5 AND a.check_out_at IS NULL
ORDER BY a.check_in_at DESC
LIMIT 1;

-- GPS tertunda saat check-in
INSERT INTO attendance_corrections
  (attendance_id, employee_id, fix_check_in, fix_check_out,
   requested_check_in_at, requested_check_out_at, reason, status, created_at)
SELECT a.id, a.employee_id, 1, 0, DATE_SUB(a.check_in_at, INTERVAL 5 MINUTE), NULL,
       'GPS perangkat tertunda saat check-in.',
       'pending', DATE_SUB(NOW(), INTERVAL 8 HOUR)
FROM attendances a
WHERE a.employee_id = 5 AND a.check_out_at IS NOT NULL
ORDER BY a.check_in_at DESC
LIMIT 1;

-- ---------------------------------------------------------------------
-- Tugas
-- ---------------------------------------------------------------------
INSERT INTO tasks (id, title, description, priority, work_location_id, created_by, due_at) VALUES
  (1, 'Rapikan display produk promo',
      'Susun ulang rak depan sesuai planogram promo akhir tahun. Pastikan label harga terpasang dan produk menghadap depan.',
      'high',   1, 3, DATE_ADD(NOW(), INTERVAL 5 HOUR)),
  (2, 'Stock opname rak minuman',
      'Hitung stok rak minuman dingin dan catat selisihnya.',
      'medium', 1, 3, DATE_ADD(NOW(), INTERVAL 1 DAY)),
  (3, 'Cek kebersihan area kasir',
      'Bersihkan meja kasir, mesin EDC, dan area antrean.',
      'low',    1, 3, DATE_SUB(NOW(), INTERVAL 1 DAY)),
  (4, 'Inventarisasi gudang blok B',
      'Cocokkan barang di blok B dengan data sistem.',
      'urgent', 2, 4, DATE_ADD(NOW(), INTERVAL 2 DAY));

INSERT INTO task_assignments
  (task_id, employee_id, status, started_at, submitted_at, submission_note,
   reviewed_by, reviewed_at, review_note)
VALUES
  (1, 5, 'todo',               NULL, NULL, NULL, NULL, NULL, NULL),
  (1, 6, 'in_progress',        DATE_SUB(NOW(), INTERVAL 1 HOUR), NULL, NULL, NULL, NULL, NULL),
  (2, 7, 'submitted',          DATE_SUB(NOW(), INTERVAL 6 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR),
       'Selisih 2 botol, sudah dicatat di form.', NULL, NULL, NULL),
  (2, 5, 'in_progress',        DATE_SUB(NOW(), INTERVAL 40 MINUTE), NULL, NULL, NULL, NULL, NULL),
  (3, 5, 'approved',           DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 27 HOUR),
       'Sudah dibersihkan.', 3, DATE_SUB(NOW(), INTERVAL 1 DAY), NULL),
  (3, 9, 'revision_requested', DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 26 HOUR),
       'Selesai.', 3, DATE_SUB(NOW(), INTERVAL 20 HOUR),
       'Foto belum menunjukkan area antrean. Mohon kirim ulang dengan foto lengkap.'),
  (4, 8, 'in_progress',        DATE_SUB(NOW(), INTERVAL 3 HOUR), NULL, NULL, NULL, NULL, NULL);

INSERT INTO task_attachments
  (task_assignment_id, uploaded_by, original_name, file_path, disk, mime_type, file_size)
SELECT a.id, 7, 'bukti_stok.jpg', 'task-attachments/bukti_stok.jpg', 'public', 'image/jpeg', 482113
FROM task_assignments a
WHERE a.task_id = 2 AND a.employee_id = 7;

INSERT INTO task_comments (task_assignment_id, user_id, body)
SELECT a.id, 3, 'Terima kasih, saya cek dulu fotonya.'
FROM task_assignments a
WHERE a.task_id = 2 AND a.employee_id = 7;

-- ---------------------------------------------------------------------
-- Cuti
-- ---------------------------------------------------------------------
INSERT INTO leave_requests
  (employee_id, leave_type_id, start_date, end_date, reason, status,
   attachment_name, reviewed_by, reviewed_at, review_note, created_at)
SELECT * FROM (
  SELECT 5 AS e, 1 AS t, DATE_ADD(CURDATE(), INTERVAL 8 DAY)  AS sd, DATE_ADD(CURDATE(), INTERVAL 10 DAY) AS ed,
         'Acara keluarga di luar kota.' AS r, 'pending' AS st, NULL AS an, NULL AS rb, NULL AS ra, NULL AS rn,
         DATE_SUB(NOW(), INTERVAL 2 DAY) AS ca
  UNION ALL SELECT 5, 3, DATE_SUB(CURDATE(), INTERVAL 25 DAY), DATE_SUB(CURDATE(), INTERVAL 24 DAY),
         'Demam dan flu.', 'approved', NULL, 3, DATE_SUB(NOW(), INTERVAL 1 DAY), NULL, DATE_SUB(NOW(), INTERVAL 20 DAY)
  UNION ALL SELECT 6, 2, DATE_ADD(CURDATE(), INTERVAL 3 DAY), DATE_ADD(CURDATE(), INTERVAL 3 DAY),
         'Mengurus perpanjangan SIM.', 'pending', NULL, NULL, NULL, NULL, DATE_SUB(NOW(), INTERVAL 2 DAY)
  UNION ALL SELECT 7, 1, DATE_ADD(CURDATE(), INTERVAL 14 DAY), DATE_ADD(CURDATE(), INTERVAL 16 DAY),
         'Liburan akhir tahun.', 'approved', NULL, 3, DATE_SUB(NOW(), INTERVAL 1 DAY),
         'Disetujui, selamat berlibur.', DATE_SUB(NOW(), INTERVAL 2 DAY)
  UNION ALL SELECT 8, 4, DATE_ADD(CURDATE(), INTERVAL 2 DAY), DATE_ADD(CURDATE(), INTERVAL 2 DAY),
         'Keperluan keluarga mendadak.', 'rejected', NULL, 2, DATE_SUB(NOW(), INTERVAL 1 DAY),
         'Stok opname gudang dijadwalkan di hari tersebut.', DATE_SUB(NOW(), INTERVAL 2 DAY)
  UNION ALL SELECT 9, 2, DATE_ADD(CURDATE(), INTERVAL 1 DAY), DATE_ADD(CURDATE(), INTERVAL 1 DAY),
         'Keperluan pribadi mendesak.', 'pending', NULL, NULL, NULL, NULL, DATE_SUB(NOW(), INTERVAL 2 DAY)
) x;

-- ---------------------------------------------------------------------
-- Notifikasi
-- ---------------------------------------------------------------------
INSERT INTO notifications (user_id, type, title, body, data) VALUES
  (5, 'schedule', 'Jadwal baru dipublikasikan', 'Jadwal minggu ini sudah tersedia. Cek jadwal Anda.',
      JSON_OBJECT('route', '/schedules')),
  (5, 'task',     'Tugas baru', 'Rapikan display produk promo — deadline hari ini.',
      JSON_OBJECT('route', '/tasks/1')),
  (5, 'leave',    'Pengajuan sakit disetujui', 'Pengajuan Sakit Anda telah disetujui.',
      JSON_OBJECT('route', '/leave')),
  (3, 'task',     'Tugas menunggu review', 'Maya Anggraini mengirim "Stock opname rak minuman".',
      JSON_OBJECT('route', '/tasks/2')),
  (3, 'leave',    'Pengajuan izin baru', 'Andi Wijaya mengajukan Izin.',
      JSON_OBJECT('route', '/leave')),
  (2, 'leave',    'Pengajuan cuti baru', 'Dewi Lestari mengajukan Cuti Tahunan.',
      JSON_OBJECT('route', '/leave')),
  (1, 'schedule', 'Jadwal dipublikasikan', 'HR mempublikasikan jadwal minggu ini.',
      JSON_OBJECT('route', '/schedules'));

-- ---------------------------------------------------------------------
-- Kinerja
-- ---------------------------------------------------------------------
INSERT INTO performance_reviews
  (id, employee_id, reviewer_id, period_start, period_end, total_score, comments, status)
VALUES
  (1, 5, 3, DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 1 MONTH), '%Y-%m-01'),
             LAST_DAY(DATE_SUB(CURDATE(), INTERVAL 1 MONTH)),
             88.70, 'Konsisten dan bertanggung jawab. Pertahankan.', 'final'),
  (2, 7, 3, DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 2 MONTH), '%Y-%m-01'),
             LAST_DAY(DATE_SUB(CURDATE(), INTERVAL 2 MONTH)),
             87.30, 'Kerja tim yang baik. Tingkatkan inisiatif.', 'final');

INSERT INTO performance_review_items (performance_review_id, criteria_id, score) VALUES
  (1, 1, 92.00), (1, 2, 88.00), (1, 3, 85.00), (1, 4, 90.00),
  (2, 1, 85.00), (2, 2, 90.00), (2, 3, 88.00), (2, 4, 87.00);

-- ---------------------------------------------------------------------
-- Audit log
-- ---------------------------------------------------------------------
INSERT INTO audit_logs (actor_id, action, subject_type, subject_id, ip_address, created_at) VALUES
  (2, 'schedule.publish',  'schedule',        1, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (2, 'employee.create',   'employee',        9, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 52 HOUR)),
  (3, 'task.create',       'task',            1, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 26 HOUR)),
  (3, 'task.approve',      'task_assignment', 1, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 22 HOUR)),
  (2, 'leave.approve',     'leave_request',   2, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 18 HOUR)),
  (1, 'auth.login',        'user',            1, '10.0.2.16', DATE_SUB(NOW(), INTERVAL 3 HOUR));
