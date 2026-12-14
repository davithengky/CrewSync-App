-- =====================================================================
-- CrewSync — Verifikasi Database
-- Jalankan:  mysql -u root crewsync_db < 04_verify.sql
-- Semua query di bawah aman dijalankan berulang.
-- =====================================================================

USE crewsync_db;

SELECT '1. Jumlah tabel (harus 24)' AS `check`;
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'crewsync_db' AND table_type = 'BASE TABLE';

SELECT '2. Jumlah foreign key (harus 35)' AS `check`;
SELECT COUNT(*) AS total_foreign_keys
FROM information_schema.table_constraints
WHERE constraint_schema = 'crewsync_db' AND constraint_type = 'FOREIGN KEY';

SELECT '3. Jumlah baris per tabel' AS `check`;
SELECT 'departments' AS tabel, COUNT(*) AS baris FROM departments
UNION ALL SELECT 'positions',              COUNT(*) FROM positions
UNION ALL SELECT 'work_locations',         COUNT(*) FROM work_locations
UNION ALL SELECT 'shifts',                 COUNT(*) FROM shifts
UNION ALL SELECT 'users',                  COUNT(*) FROM users
UNION ALL SELECT 'permissions',            COUNT(*) FROM permissions
UNION ALL SELECT 'user_permissions',       COUNT(*) FROM user_permissions
UNION ALL SELECT 'schedules',              COUNT(*) FROM schedules
UNION ALL SELECT 'schedule_histories',     COUNT(*) FROM schedule_histories
UNION ALL SELECT 'attendances',            COUNT(*) FROM attendances
UNION ALL SELECT 'attendance_corrections', COUNT(*) FROM attendance_corrections
UNION ALL SELECT 'tasks',                  COUNT(*) FROM tasks
UNION ALL SELECT 'task_assignments',       COUNT(*) FROM task_assignments
UNION ALL SELECT 'task_attachments',       COUNT(*) FROM task_attachments
UNION ALL SELECT 'task_comments',          COUNT(*) FROM task_comments
UNION ALL SELECT 'leave_types',            COUNT(*) FROM leave_types
UNION ALL SELECT 'leave_requests',         COUNT(*) FROM leave_requests
UNION ALL SELECT 'notifications',          COUNT(*) FROM notifications
UNION ALL SELECT 'performance_criteria',   COUNT(*) FROM performance_criteria
UNION ALL SELECT 'performance_reviews',    COUNT(*) FROM performance_reviews
UNION ALL SELECT 'performance_review_items', COUNT(*) FROM performance_review_items
UNION ALL SELECT 'audit_logs',             COUNT(*) FROM audit_logs
UNION ALL SELECT 'password_reset_tokens',  COUNT(*) FROM password_reset_tokens
UNION ALL SELECT 'personal_access_tokens', COUNT(*) FROM personal_access_tokens;

SELECT '4. Jadwal tanpa user/shift/lokasi (harus 0)' AS `check`;
SELECT COUNT(*) AS orphan_schedules
FROM schedules s
LEFT JOIN users u           ON u.id  = s.employee_id
LEFT JOIN shifts sh         ON sh.id = s.shift_id
LEFT JOIN work_locations wl ON wl.id = s.work_location_id
WHERE u.id IS NULL OR sh.id IS NULL OR wl.id IS NULL;

SELECT '5. Absensi yatim / ganda (harus 0 dan 0)' AS `check`;
SELECT
  (SELECT COUNT(*) FROM attendances a
     LEFT JOIN schedules s ON s.id = a.schedule_id
     LEFT JOIN users u     ON u.id = a.employee_id
     WHERE s.id IS NULL OR u.id IS NULL) AS orphan_attendances,
  (SELECT COUNT(*) FROM (
     SELECT schedule_id FROM attendances GROUP BY schedule_id HAVING COUNT(*) > 1
   ) dup) AS duplicate_schedule_attendance;

SELECT '6. Absensi tidak boleh melebihi jadwal (harus 1)' AS `check`;
SELECT IF(
  (SELECT COUNT(*) FROM attendances) <= (SELECT COUNT(*) FROM schedules),
  'OK', 'FAIL'
) AS one_to_one_ok;

SELECT '7. Jadwal berakhir sebelum mulai (harus 0)' AS `check`;
SELECT COUNT(*) AS invalid_ranges FROM schedules WHERE end_at <= start_at;

SELECT '8. Cuti dengan tanggal terbalik (harus 0)' AS `check`;
SELECT COUNT(*) AS invalid_leave_ranges FROM leave_requests WHERE end_date < start_date;

SELECT '9. View laporan mengembalikan baris' AS `check`;
SELECT 'v_attendance_daily'    AS view_name, COUNT(*) AS baris FROM v_attendance_daily
UNION ALL SELECT 'v_leave_summary',      COUNT(*) FROM v_leave_summary
UNION ALL SELECT 'v_task_productivity',  COUNT(*) FROM v_task_productivity
UNION ALL SELECT 'v_performance_scores', COUNT(*) FROM v_performance_scores
UNION ALL SELECT 'v_dashboard_owner',    COUNT(*) FROM v_dashboard_owner;

SELECT '10. Ringkasan dashboard owner' AS `check`;
SELECT * FROM v_dashboard_owner;

SELECT '11. Absensi hari ini' AS `check`;
SELECT employee_name, shift_name, attendance_status, check_in_at, check_out_at
FROM v_attendance_daily
WHERE work_date = CURDATE()
ORDER BY start_at;

SELECT '12. Cuti menunggu persetujuan' AS `check`;
SELECT u.name AS karyawan, lt.name AS jenis, l.start_date, l.end_date, l.days, l.status
FROM leave_requests l
JOIN users u      ON u.id = l.employee_id
JOIN leave_types lt ON lt.id = l.leave_type_id
WHERE l.status = 'pending'
ORDER BY l.start_date;

SELECT '13. Tugas menunggu review' AS `check`;
SELECT t.title AS tugas, u.name AS penerima, a.status, a.submitted_at
FROM task_assignments a
JOIN tasks t ON t.id = a.task_id
JOIN users u ON u.id = a.employee_id
WHERE a.status = 'submitted';

SELECT '14. Skor kinerja terbaru' AS `check`;
SELECT employee_name, period_start, period_end, total_score, review_status
FROM v_performance_scores
WHERE criteria_name = (SELECT name FROM performance_criteria ORDER BY id LIMIT 1)
ORDER BY period_end DESC;
