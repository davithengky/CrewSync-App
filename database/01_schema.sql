-- =====================================================================
-- CrewSync — Database Schema
-- MySQL 8.x / MariaDB 10.6+  |  Engine InnoDB  |  Charset utf8mb4
--
-- Catatan desain:
--  * Satu tabel `users` merangkap akun login + profil karyawan.
--    Frontend (Flutter) memakai `employee_id == users.id` di seluruh
--    endpoint (schedules, attendances, task_assignments, leave,
--    performance), jadi tabel `employees` terpisah tidak diperlukan.
--  * Tidak ada soft delete. Penghapusan master data dijaga FK RESTRICT
--    dan aplikasi memakai `is_active` untuk menonaktifkan data.
--  * `attendances` hanya menyimpan baris yang benar-benar check-in.
--    Status absent / incomplete / not_started dihitung dari jadwal
--    (lihat view v_attendance_daily).
--
-- Jalankan:  mysql -u root < 01_schema.sql
-- =====================================================================

DROP DATABASE IF EXISTS crewsync_db;
CREATE DATABASE crewsync_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE crewsync_db;

SET NAMES utf8mb4;
SET time_zone = '+07:00';

-- ---------------------------------------------------------------------
-- A. MASTER DATA
-- ---------------------------------------------------------------------

CREATE TABLE departments (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(100)    NOT NULL,
  description VARCHAR(255)    NULL,
  is_active   TINYINT(1)      NOT NULL DEFAULT 1,
  created_at  TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_departments_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE positions (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name        VARCHAR(100)    NOT NULL,
  description VARCHAR(255)    NULL,
  is_active   TINYINT(1)      NOT NULL DEFAULT 1,
  created_at  TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_positions_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE work_locations (
  id                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name                 VARCHAR(120)    NOT NULL,
  address              VARCHAR(255)    NOT NULL,
  latitude             DECIMAL(10,7)   NOT NULL,
  longitude            DECIMAL(10,7)   NOT NULL,
  attendance_radius_m  INT UNSIGNED    NOT NULL DEFAULT 100,
  is_active            TINYINT(1)      NOT NULL DEFAULT 1,
  created_at           TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at           TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_work_locations_name (name),
  KEY idx_work_locations_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE shifts (
  id                     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name                   VARCHAR(80)     NOT NULL,
  start_time             TIME            NOT NULL,
  end_time               TIME            NOT NULL,
  break_duration_minutes INT UNSIGNED    NOT NULL DEFAULT 60,
  grace_period_minutes   INT UNSIGNED    NOT NULL DEFAULT 15,
  is_active              TINYINT(1)      NOT NULL DEFAULT 1,
  created_at             TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at             TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_shifts_name (name),
  KEY idx_shifts_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- B. AUTH & ACCESS CONTROL
-- ---------------------------------------------------------------------

CREATE TABLE users (
  id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  employee_code     VARCHAR(30)     NOT NULL,
  name              VARCHAR(120)    NOT NULL,
  email             VARCHAR(150)    NOT NULL,
  password          VARCHAR(255)    NOT NULL,
  phone             VARCHAR(30)     NULL,
  role              ENUM('owner','hr','supervisor','employee') NOT NULL DEFAULT 'employee',
  is_active         TINYINT(1)      NOT NULL DEFAULT 1,
  join_date         DATE            NULL,
  department_id     BIGINT UNSIGNED NULL,
  position_id       BIGINT UNSIGNED NULL,
  work_location_id  BIGINT UNSIGNED NULL,
  supervisor_id     BIGINT UNSIGNED NULL,
  email_verified_at TIMESTAMP       NULL,
  remember_token    VARCHAR(100)    NULL,
  created_at        TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_employee_code (employee_code),
  KEY idx_users_department (department_id),
  KEY idx_users_position (position_id),
  KEY idx_users_work_location (work_location_id),
  KEY idx_users_supervisor (supervisor_id),
  KEY idx_users_role_active (role, is_active),
  CONSTRAINT fk_users_department
    FOREIGN KEY (department_id) REFERENCES departments (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_users_position
    FOREIGN KEY (position_id) REFERENCES positions (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_users_work_location
    FOREIGN KEY (work_location_id) REFERENCES work_locations (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_users_supervisor
    FOREIGN KEY (supervisor_id) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE permissions (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(60)     NOT NULL,
  label      VARCHAR(120)    NOT NULL,
  created_at TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_permissions_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_permissions (
  user_id       BIGINT UNSIGNED NOT NULL,
  permission_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (user_id, permission_id),
  KEY idx_user_permissions_permission (permission_id),
  CONSTRAINT fk_user_permissions_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_user_permissions_permission
    FOREIGN KEY (permission_id) REFERENCES permissions (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE password_reset_tokens (
  email      VARCHAR(150) NOT NULL,
  token      VARCHAR(255) NOT NULL,
  created_at TIMESTAMP    NULL,
  PRIMARY KEY (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE personal_access_tokens (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  tokenable_type VARCHAR(255)    NOT NULL,
  tokenable_id   BIGINT UNSIGNED NOT NULL,
  name           VARCHAR(255)    NOT NULL,
  token          CHAR(64)        NOT NULL,
  abilities      TEXT            NULL,
  last_used_at   TIMESTAMP       NULL,
  expires_at     TIMESTAMP       NULL,
  created_at     TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_personal_access_tokens_token (token),
  KEY idx_personal_access_tokens_tokenable (tokenable_type, tokenable_id),
  KEY idx_personal_access_tokens_expires (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- C. PENJADWALAN
-- ---------------------------------------------------------------------

CREATE TABLE schedules (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  employee_id      BIGINT UNSIGNED NOT NULL,
  shift_id         BIGINT UNSIGNED NOT NULL,
  work_location_id BIGINT UNSIGNED NOT NULL,
  work_date        DATE            NOT NULL,
  start_at         DATETIME        NOT NULL,
  end_at           DATETIME        NOT NULL,
  status           ENUM('draft','published','completed','cancelled') NOT NULL DEFAULT 'draft',
  published_at     DATETIME        NULL,
  created_by       BIGINT UNSIGNED NULL,
  notes            VARCHAR(255)    NULL,
  created_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_schedules_employee_date (employee_id, work_date),
  KEY idx_schedules_status_date (status, work_date),
  KEY idx_schedules_shift (shift_id),
  KEY idx_schedules_location (work_location_id),
  CONSTRAINT fk_schedules_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_schedules_shift
    FOREIGN KEY (shift_id) REFERENCES shifts (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_schedules_location
    FOREIGN KEY (work_location_id) REFERENCES work_locations (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_schedules_created_by
    FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_schedules_range CHECK (end_at > start_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE schedule_histories (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  schedule_id BIGINT UNSIGNED NOT NULL,
  changed_by  BIGINT UNSIGNED NULL,
  action      ENUM('created','updated','published','cancelled') NOT NULL,
  reason      VARCHAR(255)    NULL,
  created_at  TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_schedule_histories_schedule (schedule_id, created_at),
  CONSTRAINT fk_schedule_histories_schedule
    FOREIGN KEY (schedule_id) REFERENCES schedules (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_schedule_histories_user
    FOREIGN KEY (changed_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- D. ABSENSI
-- ---------------------------------------------------------------------

CREATE TABLE attendances (
  id                    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  schedule_id           BIGINT UNSIGNED NOT NULL,
  employee_id           BIGINT UNSIGNED NOT NULL,
  check_in_at           DATETIME        NOT NULL,
  check_out_at          DATETIME        NULL,
  check_in_lat          DECIMAL(10,7)   NULL,
  check_in_lng          DECIMAL(10,7)   NULL,
  check_out_lat         DECIMAL(10,7)   NULL,
  check_out_lng         DECIMAL(10,7)   NULL,
  check_in_distance_m   DECIMAL(8,1)    NULL,
  check_in_accuracy_m   DECIMAL(8,1)    NULL,
  check_out_accuracy_m  DECIMAL(8,1)    NULL,
  status                ENUM('present','late','corrected') NOT NULL DEFAULT 'present',
  notes                 VARCHAR(255)    NULL,
  created_at            TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at            TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_attendances_schedule (schedule_id),
  KEY idx_attendances_employee_time (employee_id, check_in_at),
  KEY idx_attendances_status (status),
  CONSTRAINT fk_attendances_schedule
    FOREIGN KEY (schedule_id) REFERENCES schedules (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_attendances_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE attendance_corrections (
  id                      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  attendance_id           BIGINT UNSIGNED NOT NULL,
  employee_id             BIGINT UNSIGNED NOT NULL,
  fix_check_in            TINYINT(1)      NOT NULL DEFAULT 0,
  fix_check_out           TINYINT(1)      NOT NULL DEFAULT 0,
  requested_check_in_at   DATETIME        NULL,
  requested_check_out_at  DATETIME        NULL,
  reason                  VARCHAR(255)    NOT NULL,
  status                  ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  reviewed_by             BIGINT UNSIGNED NULL,
  reviewed_at             DATETIME        NULL,
  review_note             VARCHAR(255)    NULL,
  created_at              TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at              TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_corrections_attendance_status (attendance_id, status),
  KEY idx_corrections_employee (employee_id),
  KEY idx_corrections_status (status),
  CONSTRAINT fk_corrections_attendance
    FOREIGN KEY (attendance_id) REFERENCES attendances (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_corrections_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_corrections_reviewer
    FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- E. TUGAS
-- ---------------------------------------------------------------------

CREATE TABLE tasks (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title            VARCHAR(150)    NOT NULL,
  description      TEXT            NULL,
  priority         ENUM('low','medium','high','urgent') NOT NULL DEFAULT 'medium',
  work_location_id BIGINT UNSIGNED NULL,
  created_by       BIGINT UNSIGNED NULL,
  due_at           DATETIME        NULL,
  created_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_tasks_due_priority (due_at, priority),
  KEY idx_tasks_location (work_location_id),
  KEY idx_tasks_creator (created_by),
  CONSTRAINT fk_tasks_location
    FOREIGN KEY (work_location_id) REFERENCES work_locations (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT fk_tasks_created_by
    FOREIGN KEY (created_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE task_assignments (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  task_id         BIGINT UNSIGNED NOT NULL,
  employee_id     BIGINT UNSIGNED NOT NULL,
  status          ENUM('todo','in_progress','submitted','approved','revision_requested') NOT NULL DEFAULT 'todo',
  started_at      DATETIME        NULL,
  submitted_at    DATETIME        NULL,
  submission_note VARCHAR(255)    NULL,
  reviewed_by     BIGINT UNSIGNED NULL,
  reviewed_at     DATETIME        NULL,
  review_note     VARCHAR(255)    NULL,
  created_at      TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_task_assignments_task_employee (task_id, employee_id),
  KEY idx_task_assignments_employee (employee_id),
  KEY idx_task_assignments_status (status),
  CONSTRAINT fk_task_assignments_task
    FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_task_assignments_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_task_assignments_reviewer
    FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE task_attachments (
  id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  task_assignment_id BIGINT UNSIGNED NOT NULL,
  uploaded_by        BIGINT UNSIGNED NULL,
  original_name      VARCHAR(255)    NOT NULL,
  file_path          VARCHAR(255)    NULL,
  disk               VARCHAR(30)     NOT NULL DEFAULT 'public',
  mime_type          VARCHAR(100)    NOT NULL,
  file_size          BIGINT UNSIGNED NOT NULL DEFAULT 0,
  created_at         TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_task_attachments_assignment (task_assignment_id),
  CONSTRAINT fk_task_attachments_assignment
    FOREIGN KEY (task_assignment_id) REFERENCES task_assignments (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_task_attachments_uploader
    FOREIGN KEY (uploaded_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE task_comments (
  id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  task_assignment_id BIGINT UNSIGNED NOT NULL,
  user_id            BIGINT UNSIGNED NOT NULL,
  body               TEXT            NOT NULL,
  created_at         TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_task_comments_assignment (task_assignment_id, created_at),
  CONSTRAINT fk_task_comments_assignment
    FOREIGN KEY (task_assignment_id) REFERENCES task_assignments (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_task_comments_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- F. CUTI
-- ---------------------------------------------------------------------

CREATE TABLE leave_types (
  id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name                VARCHAR(80)     NOT NULL,
  requires_attachment TINYINT(1)      NOT NULL DEFAULT 0,
  is_active           TINYINT(1)      NOT NULL DEFAULT 1,
  created_at          TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_leave_types_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE leave_requests (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  employee_id      BIGINT UNSIGNED NOT NULL,
  leave_type_id    BIGINT UNSIGNED NOT NULL,
  start_date       DATE            NOT NULL,
  end_date         DATE            NOT NULL,
  days             INT             GENERATED ALWAYS AS (DATEDIFF(end_date, start_date) + 1) STORED,
  reason           VARCHAR(255)    NOT NULL,
  status           ENUM('pending','approved','rejected','cancelled') NOT NULL DEFAULT 'pending',
  attachment_name  VARCHAR(255)    NULL,
  attachment_path  VARCHAR(255)    NULL,
  reviewed_by      BIGINT UNSIGNED NULL,
  reviewed_at      DATETIME        NULL,
  review_note      VARCHAR(255)    NULL,
  created_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_leave_requests_employee_status (employee_id, status),
  KEY idx_leave_requests_range (start_date, end_date),
  KEY idx_leave_requests_status (status),
  CONSTRAINT fk_leave_requests_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_leave_requests_type
    FOREIGN KEY (leave_type_id) REFERENCES leave_types (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_leave_requests_reviewer
    FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_leave_requests_range CHECK (end_date >= start_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- G. NOTIFIKASI & AUDIT
-- ---------------------------------------------------------------------

CREATE TABLE notifications (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  type       VARCHAR(40)     NOT NULL,
  title      VARCHAR(150)    NOT NULL,
  body       VARCHAR(255)    NOT NULL,
  data       JSON            NULL,
  read_at    DATETIME        NULL,
  created_at TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notifications_user_read (user_id, read_at),
  KEY idx_notifications_created (created_at),
  CONSTRAINT fk_notifications_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE audit_logs (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  actor_id     BIGINT UNSIGNED NULL,
  action       VARCHAR(80)     NOT NULL,
  subject_type VARCHAR(60)     NOT NULL,
  subject_id   BIGINT UNSIGNED NULL,
  ip_address   VARCHAR(45)     NULL,
  user_agent   VARCHAR(255)    NULL,
  meta         JSON            NULL,
  created_at   TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_audit_logs_subject (subject_type, subject_id),
  KEY idx_audit_logs_action_time (action, created_at),
  KEY idx_audit_logs_actor (actor_id),
  CONSTRAINT fk_audit_logs_actor
    FOREIGN KEY (actor_id) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- H. KINERJA
-- ---------------------------------------------------------------------

CREATE TABLE performance_criteria (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(100)    NOT NULL,
  weight     DECIMAL(5,2)    NOT NULL DEFAULT 0,
  is_active  TINYINT(1)      NOT NULL DEFAULT 1,
  created_at TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_performance_criteria_name (name),
  CONSTRAINT chk_performance_criteria_weight CHECK (weight >= 0 AND weight <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE performance_reviews (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  employee_id  BIGINT UNSIGNED NOT NULL,
  reviewer_id  BIGINT UNSIGNED NOT NULL,
  period_start DATE            NOT NULL,
  period_end   DATE            NOT NULL,
  total_score  DECIMAL(5,2)    NOT NULL DEFAULT 0,
  comments     VARCHAR(500)    NULL,
  status       ENUM('draft','final') NOT NULL DEFAULT 'final',
  created_at   TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMP       NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_performance_reviews_period (employee_id, period_start, period_end),
  KEY idx_performance_reviews_reviewer (reviewer_id),
  KEY idx_performance_reviews_period_end (period_end),
  CONSTRAINT fk_performance_reviews_employee
    FOREIGN KEY (employee_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_performance_reviews_reviewer
    FOREIGN KEY (reviewer_id) REFERENCES users (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_performance_reviews_range CHECK (period_end >= period_start),
  CONSTRAINT chk_performance_reviews_score CHECK (total_score >= 0 AND total_score <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE performance_review_items (
  id                    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  performance_review_id BIGINT UNSIGNED NOT NULL,
  criteria_id           BIGINT UNSIGNED NOT NULL,
  score                 DECIMAL(5,2)    NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_performance_review_items (performance_review_id, criteria_id),
  KEY idx_performance_review_items_criteria (criteria_id),
  CONSTRAINT fk_performance_review_items_review
    FOREIGN KEY (performance_review_id) REFERENCES performance_reviews (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_performance_review_items_criteria
    FOREIGN KEY (criteria_id) REFERENCES performance_criteria (id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_performance_review_items_score CHECK (score >= 0 AND score <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
