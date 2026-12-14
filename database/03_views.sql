-- =====================================================================
-- CrewSync — Reporting Views
-- Semua view dipakai untuk dashboard & modul laporan frontend.
--
-- Jalankan:  mysql -u root crewsync_db < 03_views.sql
-- =====================================================================

USE crewsync_db;

-- ---------------------------------------------------------------------
-- 1. Rekap absensi harian per jadwal
--    (menghasilkan status turunan yang dihitung aplikasi Flutter)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_attendance_daily AS
SELECT
  s.id               AS schedule_id,
  s.work_date        AS work_date,
  s.employee_id      AS employee_id,
  u.employee_code    AS employee_code,
  u.name             AS employee_name,
  d.name             AS department_name,
  wl.name            AS work_location_name,
  sh.name            AS shift_name,
  s.start_at         AS start_at,
  s.end_at           AS end_at,
  s.status           AS schedule_status,
  a.id               AS attendance_id,
  a.check_in_at      AS check_in_at,
  a.check_out_at     AS check_out_at,
  a.check_in_distance_m AS check_in_distance_m,
  a.check_in_accuracy_m AS check_in_accuracy_m,
  a.notes            AS notes,
  CASE
    WHEN a.id IS NULL AND NOW() > DATE_ADD(s.start_at, INTERVAL sh.grace_period_minutes MINUTE)
      THEN 'absent'
    WHEN a.id IS NULL
      THEN 'not_started'
    WHEN a.check_out_at IS NULL AND NOW() > s.end_at
      THEN 'incomplete'
    ELSE a.status
  END AS attendance_status
FROM schedules s
JOIN users u            ON u.id  = s.employee_id
JOIN shifts sh          ON sh.id = s.shift_id
JOIN work_locations wl  ON wl.id = s.work_location_id
LEFT JOIN departments d ON d.id  = u.department_id
LEFT JOIN attendances a ON a.schedule_id = s.id
WHERE s.status IN ('published', 'completed');

-- ---------------------------------------------------------------------
-- 2. Rekap cuti per karyawan
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_leave_summary AS
SELECT
  u.id            AS employee_id,
  u.employee_code AS employee_code,
  u.name          AS employee_name,
  d.name          AS department_name,
  COUNT(l.id)                                              AS total_requests,
  COALESCE(SUM(CASE WHEN l.status = 'pending'   THEN 1 ELSE 0 END), 0) AS pending,
  COALESCE(SUM(CASE WHEN l.status = 'approved'  THEN 1 ELSE 0 END), 0) AS approved,
  COALESCE(SUM(CASE WHEN l.status = 'rejected'  THEN 1 ELSE 0 END), 0) AS rejected,
  COALESCE(SUM(CASE WHEN l.status = 'cancelled' THEN 1 ELSE 0 END), 0) AS cancelled,
  COALESCE(SUM(CASE WHEN l.status = 'approved'  THEN l.days ELSE 0 END), 0) AS approved_days
FROM users u
LEFT JOIN departments d    ON d.id = u.department_id
LEFT JOIN leave_requests l ON l.employee_id = u.id
GROUP BY u.id, u.employee_code, u.name, d.name;

-- ---------------------------------------------------------------------
-- 3. Produktivitas tugas per karyawan
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_task_productivity AS
SELECT
  u.id            AS employee_id,
  u.employee_code AS employee_code,
  u.name          AS employee_name,
  d.name          AS department_name,
  COUNT(a.id)                                                        AS total_assignments,
  COALESCE(SUM(CASE WHEN a.status = 'approved'           THEN 1 ELSE 0 END), 0) AS approved,
  COALESCE(SUM(CASE WHEN a.status = 'submitted'          THEN 1 ELSE 0 END), 0) AS waiting_review,
  COALESCE(SUM(CASE WHEN a.status = 'in_progress'        THEN 1 ELSE 0 END), 0) AS in_progress,
  COALESCE(SUM(CASE WHEN a.status = 'revision_requested' THEN 1 ELSE 0 END), 0) AS revision,
  COALESCE(SUM(CASE WHEN a.status = 'todo'               THEN 1 ELSE 0 END), 0) AS todo,
  COALESCE(SUM(CASE WHEN t.due_at < NOW() AND a.status <> 'approved' THEN 1 ELSE 0 END), 0) AS overdue,
  ROUND(
    CASE WHEN COUNT(a.id) = 0 THEN 0
         ELSE SUM(CASE WHEN a.status = 'approved' THEN 1 ELSE 0 END) * 100 / COUNT(a.id)
    END, 2
  ) AS completion_rate
FROM users u
LEFT JOIN departments d     ON d.id = u.department_id
LEFT JOIN task_assignments a ON a.employee_id = u.id
LEFT JOIN tasks t           ON t.id = a.task_id
GROUP BY u.id, u.employee_code, u.name, d.name;

-- ---------------------------------------------------------------------
-- 4. Skor kinerja per kriteria
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_performance_scores AS
SELECT
  r.id            AS review_id,
  r.employee_id   AS employee_id,
  u.employee_code AS employee_code,
  u.name          AS employee_name,
  rv.name         AS reviewer_name,
  r.period_start  AS period_start,
  r.period_end    AS period_end,
  r.total_score   AS total_score,
  r.status        AS review_status,
  c.name          AS criteria_name,
  c.weight        AS criteria_weight,
  i.score         AS criteria_score,
  ROUND(c.weight * i.score / 100, 2) AS weighted_score
FROM performance_reviews r
JOIN users u                     ON u.id  = r.employee_id
JOIN users rv                    ON rv.id = r.reviewer_id
JOIN performance_review_items i  ON i.performance_review_id = r.id
JOIN performance_criteria c      ON c.id = i.criteria_id;

-- ---------------------------------------------------------------------
-- 5. Ringkasan dashboard owner (hari ini)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_dashboard_owner AS
SELECT
  (SELECT COUNT(*) FROM users)                                            AS total_employees,
  (SELECT COUNT(*) FROM users WHERE is_active = 1)                        AS active_employees,
  (SELECT COUNT(*) FROM v_attendance_daily
     WHERE work_date = CURDATE() AND attendance_status IN ('present', 'late', 'corrected')) AS present_today,
  (SELECT COUNT(*) FROM v_attendance_daily
     WHERE work_date = CURDATE() AND attendance_status = 'late')          AS late_today,
  (SELECT COUNT(*) FROM v_attendance_daily
     WHERE work_date = CURDATE() AND attendance_status = 'absent')        AS absent_today,
  (SELECT COUNT(*) FROM task_assignments WHERE status <> 'approved')      AS active_tasks,
  (SELECT COUNT(*) FROM leave_requests WHERE status = 'pending')          AS pending_leaves,
  (SELECT COUNT(*) FROM schedules WHERE status = 'draft')                 AS draft_schedules,
  (SELECT COUNT(*) FROM schedules WHERE status = 'published'
     AND work_date = CURDATE())                                           AS schedules_today;
