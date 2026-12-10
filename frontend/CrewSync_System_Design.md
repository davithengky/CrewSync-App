---
title: CrewSync System Design
version: 2.0
status: Development Specification
date: 10 December 2026
project: CrewSync
---

# CREWSYNC
# SYSTEM DESIGN DOCUMENT

## 1. SYSTEM OVERVIEW

### 1.1 Architecture Overview

CrewSync menggunakan arsitektur client-server.

Komponen utama:

1. Flutter sebagai aplikasi Android.
2. Laravel sebagai backend REST API.
3. MySQL sebagai database.
4. Laravel Sanctum untuk autentikasi.
5. Laragon sebagai local development environment.

Flutter tidak boleh mengakses database MySQL secara langsung.
Seluruh komunikasi data dilakukan melalui REST API Laravel.

### 1.2 Technology Stack

| Layer | Technology |
|---|---|
| Mobile | Flutter |
| Language | Dart |
| State Management | Riverpod |
| Routing | GoRouter |
| HTTP Client | Dio |
| Backend | Laravel |
| API | REST API |
| Authentication | Laravel Sanctum |
| Database | MySQL |
| Local Server | Laragon |
| Notification | Laravel Database Notification |
| Push Notification | Firebase Cloud Messaging (future) |

### 1.3 High-Level Architecture

                FLUTTER ANDROID APP
                         |
                         |
                 DIO HTTP CLIENT
                         |
                         |
                   REST API
                         |
                         |
                  LARAVEL BACKEND
                         |
       -------------------------------------
       |          |          |             |
   Middleware  Controller  Service      Policy
       |          |          |             |
       -------------------------------------
                         |
                    ELOQUENT ORM
                         |
                       MYSQL

### 1.4 Main Architecture Principles

- Separation of concerns.
- API-based communication.
- Server-side authorization.
- Centralized business logic.
- Database transaction for critical operations.
- Feature-based Flutter architecture.
- Reusable UI components.
- Consistent API response.
- Maintainable code structure.

## 2. PROJECT STRUCTURE

### 2.1 Flutter Project Structure

Gunakan struktur feature-first.

lib/
|
|-- main.dart
|-- app/
|   |-- app.dart
|   |-- router/
|   |   |-- app_router.dart
|   |   |-- route_names.dart
|   |-- theme/
|   |   |-- app_theme.dart
|   |   |-- app_colors.dart
|   |   |-- app_text_styles.dart
|   |-- constants/
|   |-- config/
|
|-- core/
|   |-- network/
|   |   |-- dio_client.dart
|   |   |-- api_endpoints.dart
|   |   |-- api_interceptor.dart
|   |   |-- api_exception.dart
|   |-- storage/
|   |   |-- secure_storage_service.dart
|   |-- utils/
|   |-- widgets/
|   |-- errors/
|
|-- features/
|   |-- auth/
|   |   |-- data/
|   |   |-- domain/
|   |   |-- presentation/
|   |
|   |-- dashboard/
|   |-- employees/
|   |-- departments/
|   |-- positions/
|   |-- work_locations/
|   |-- shifts/
|   |-- schedules/
|   |-- attendance/
|   |-- tasks/
|   |-- leave/
|   |-- performance/
|   |-- reports/
|   |-- notifications/
|   |-- profile/
|
|-- shared/
|   |-- widgets/
|   |-- models/
|   |-- providers/

Setiap feature dapat memiliki:

data/
- models
- repositories
- datasources

domain/
- entities
- repositories
- usecases (jika diperlukan)

presentation/
- pages
- widgets
- providers

Tidak semua feature harus memaksakan seluruh layer.
Gunakan pemisahan sesuai kompleksitas fitur.

### 2.2 Backend Laravel Structure

app/
|
|-- Http/
|   |-- Controllers/
|   |   |-- Api/V1/
|   |-- Requests/
|   |-- Resources/
|   |-- Middleware/
|
|-- Models/
|
|-- Policies/
|
|-- Services/
|
|-- Notifications/
|
|-- Jobs/
|
|-- Enums/
|
|-- Exceptions/

database/
|
|-- migrations/
|-- seeders/
|-- factories/

routes/
|
|-- api.php

tests/
|
|-- Feature/
|-- Unit/

Tanggung jawab:

Controller:
- Menerima HTTP request.
- Memanggil service.
- Mengembalikan response.

Form Request:
- Validasi input.

Service:
- Menjalankan business logic.
- Mengelola database transaction.
- Mengatur proses lintas model.

Policy:
- Memeriksa hak akses resource.

Model:
- Relasi database.
- Casting.
- Query scope.

API Resource:
- Menentukan format response.

Job:
- Menjalankan proses asynchronous jika diperlukan.

## 3. AUTHENTICATION DESIGN

### 3.1 Authentication Flow

1. User memasukkan email dan password.
2. Flutter mengirim request login.
3. Laravel memvalidasi kredensial.
4. Laravel memeriksa status akun.
5. Laravel membuat Sanctum token.
6. API mengembalikan token dan informasi user.
7. Flutter menyimpan token menggunakan secure storage.
8. Flutter mengambil informasi profil dan role.
9. GoRouter mengarahkan user ke dashboard sesuai role.

### 3.2 Token Management

- Gunakan Laravel Sanctum personal access token.
- Token hanya dikirim melalui HTTPS pada production.
- Token disimpan menggunakan secure storage.
- Logout harus menghapus token pada server.
- Logout juga harus membersihkan token lokal.
- Jangan menyimpan password pengguna.
- Jangan menaruh token dalam source code.

### 3.3 Role Handling

Role utama:

- owner
- hr
- supervisor
- employee

Backend mengirim role pengguna melalui endpoint profile/auth/me.

Flutter menggunakan role untuk menentukan navigasi.
Namun, backend tetap menjadi sumber otorisasi utama.

## 4. DATABASE DESIGN

### 4.1 Database Configuration

Database name:

crewsync_db

Engine:
InnoDB

Charset:
utf8mb4

Primary key:
BIGINT UNSIGNED AUTO_INCREMENT

Foreign key:
BIGINT UNSIGNED

Timestamp:
created_at, updated_at

Gunakan soft delete pada entitas yang membutuhkan histori.

Waktu transaksi harus disimpan secara konsisten.
Gunakan UTC sebagai standar penyimpanan apabila konfigurasi
environment mendukungnya, kemudian tampilkan berdasarkan timezone
perusahaan. Untuk instalasi lokal, timezone harus ditetapkan secara
eksplisit dan tidak boleh berubah-ubah antarservice.

### 4.2 Database Tables

#### A. companies

Menyimpan informasi perusahaan.

| Column | Type | Description |
|---|---|---|
| id | BIGINT PK | Company ID |
| name | VARCHAR(150) | Nama perusahaan |
| email | VARCHAR(150) | Email |
| phone | VARCHAR(30) | Telepon |
| address | TEXT | Alamat |
| timezone | VARCHAR(60) | Timezone |
| is_active | BOOLEAN | Status |
| created_at | TIMESTAMP | Created |
| updated_at | TIMESTAMP | Updated |

#### B. roles

| Column | Type |
|---|---|
| id | BIGINT PK |
| name | VARCHAR(50) |
| display_name | VARCHAR(100) |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Nilai role:

- owner
- hr
- supervisor
- employee

#### C. users

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| role_id | BIGINT FK |
| name | VARCHAR(150) |
| email | VARCHAR(150) UNIQUE |
| password | VARCHAR(255) |
| phone | VARCHAR(30) NULL |
| is_active | BOOLEAN |
| email_verified_at | TIMESTAMP NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Password wajib disimpan dalam bentuk hash.

#### D. departments

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(100) |
| description | TEXT NULL |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Unique:
(company_id, name)

#### E. positions

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(100) |
| description | TEXT NULL |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### F. work_locations

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(150) |
| address | TEXT |
| latitude | DECIMAL(10,7) |
| longitude | DECIMAL(10,7) |
| attendance_radius_m | INTEGER |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### G. employees

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| user_id | BIGINT FK |
| employee_code | VARCHAR(50) |
| department_id | BIGINT FK |
| position_id | BIGINT FK |
| work_location_id | BIGINT FK |
| supervisor_id | BIGINT FK NULL |
| join_date | DATE |
| employment_status | VARCHAR(30) |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Unique:
(company_id, employee_code)

Catatan:
supervisor_id mengacu pada employees.id.

#### H. shifts

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(100) |
| start_time | TIME |
| end_time | TIME |
| break_duration_minutes | INTEGER |
| grace_period_minutes | INTEGER |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Shift dapat melewati tengah malam.
Penentuan tanggal aktual dilakukan ketika jadwal dibuat.

#### I. schedules

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| employee_id | BIGINT FK |
| shift_id | BIGINT FK |
| work_location_id | BIGINT FK |
| work_date | DATE |
| start_at | DATETIME |
| end_at | DATETIME |
| status | VARCHAR(20) |
| published_at | DATETIME NULL |
| created_by | BIGINT FK |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Status:

- draft
- published
- cancelled
- completed

start_at dan end_at menyimpan waktu aktual.

work_date adalah tanggal dimulainya shift.

#### J. schedule_histories

| Column | Type |
|---|---|
| id | BIGINT PK |
| schedule_id | BIGINT FK |
| changed_by | BIGINT FK |
| old_values | JSON |
| new_values | JSON |
| reason | TEXT NULL |
| created_at | TIMESTAMP |

#### K. attendance

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| schedule_id | BIGINT FK |
| employee_id | BIGINT FK |
| check_in_at | DATETIME NULL |
| check_in_latitude | DECIMAL(10,7) NULL |
| check_in_longitude | DECIMAL(10,7) NULL |
| check_in_accuracy_m | DECIMAL(8,2) NULL |
| check_in_distance_m | DECIMAL(8,2) NULL |
| check_out_at | DATETIME NULL |
| check_out_latitude | DECIMAL(10,7) NULL |
| check_out_longitude | DECIMAL(10,7) NULL |
| check_out_accuracy_m | DECIMAL(8,2) NULL |
| check_out_distance_m | DECIMAL(8,2) NULL |
| status | VARCHAR(30) |
| notes | TEXT NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Untuk MVP, satu schedule hanya memiliki satu record attendance.
Gunakan unique constraint pada schedule_id.

#### L. attendance_corrections

| Column | Type |
|---|---|
| id | BIGINT PK |
| attendance_id | BIGINT FK |
| requested_by | BIGINT FK |
| requested_check_in | DATETIME NULL |
| requested_check_out | DATETIME NULL |
| reason | TEXT |
| status | VARCHAR(20) |
| reviewed_by | BIGINT FK NULL |
| reviewed_at | DATETIME NULL |
| review_note | TEXT NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### M. leave_types

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(80) |
| requires_attachment | BOOLEAN |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### N. leave_requests

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| employee_id | BIGINT FK |
| leave_type_id | BIGINT FK |
| start_date | DATE |
| end_date | DATE |
| reason | TEXT |
| attachment_path | VARCHAR(255) NULL |
| status | VARCHAR(20) |
| reviewed_by | BIGINT FK NULL |
| reviewed_at | DATETIME NULL |
| review_note | TEXT NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### O. tasks

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| created_by | BIGINT FK |
| title | VARCHAR(180) |
| description | TEXT NULL |
| priority | VARCHAR(20) |
| due_at | DATETIME NULL |
| work_location_id | BIGINT FK NULL |
| status | VARCHAR(30) |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### P. task_assignments

| Column | Type |
|---|---|
| id | BIGINT PK |
| task_id | BIGINT FK |
| employee_id | BIGINT FK |
| status | VARCHAR(30) |
| started_at | DATETIME NULL |
| submitted_at | DATETIME NULL |
| reviewed_by | BIGINT FK NULL |
| reviewed_at | DATETIME NULL |
| review_note | TEXT NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

Unique:
(task_id, employee_id)

#### Q. task_attachments

| Column | Type |
|---|---|
| id | BIGINT PK |
| task_assignment_id | BIGINT FK |
| uploaded_by | BIGINT FK |
| file_path | VARCHAR(255) |
| original_name | VARCHAR(255) |
| mime_type | VARCHAR(100) |
| file_size | BIGINT |
| created_at | TIMESTAMP |

#### R. task_comments

| Column | Type |
|---|---|
| id | BIGINT PK |
| task_assignment_id | BIGINT FK |
| user_id | BIGINT FK |
| body | TEXT |
| created_at | TIMESTAMP |

#### S. performance_criteria

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| name | VARCHAR(120) |
| weight | DECIMAL(5,2) |
| is_active | BOOLEAN |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### T. performance_reviews

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| employee_id | BIGINT FK |
| reviewer_id | BIGINT FK |
| period_start | DATE |
| period_end | DATE |
| total_score | DECIMAL(5,2) |
| comments | TEXT NULL |
| status | VARCHAR(30) |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### U. performance_review_items

| Column | Type |
|---|---|
| id | BIGINT PK |
| performance_review_id | BIGINT FK |
| performance_criteria_id | BIGINT FK |
| score | DECIMAL(5,2) |
| comment | TEXT NULL |
| created_at | TIMESTAMP |
| updated_at | TIMESTAMP |

#### V. notifications

| Column | Type |
|---|---|
| id | BIGINT PK |
| user_id | BIGINT FK |
| type | VARCHAR(100) |
| title | VARCHAR(150) |
| body | TEXT |
| data | JSON NULL |
| read_at | DATETIME NULL |
| created_at | TIMESTAMP |

#### W. audit_logs

| Column | Type |
|---|---|
| id | BIGINT PK |
| company_id | BIGINT FK |
| actor_user_id | BIGINT FK |
| action | VARCHAR(100) |
| subject_type | VARCHAR(100) |
| subject_id | BIGINT NULL |
| old_values | JSON NULL |
| new_values | JSON NULL |
| ip_address | VARCHAR(45) NULL |
| user_agent | TEXT NULL |
| created_at | TIMESTAMP |

Jangan menyimpan password, token, atau informasi rahasia dalam audit log.

### 4.3 Database Relationships

Relasi utama:

- Company memiliki banyak Users.
- Company memiliki banyak Departments.
- Company memiliki banyak Positions.
- Company memiliki banyak Work Locations.
- User memiliki satu Employee Profile.
- Department memiliki banyak Employees.
- Position memiliki banyak Employees.
- Employee menerima banyak Schedules.
- Shift digunakan oleh banyak Schedules.
- Work Location digunakan oleh banyak Schedules.
- Schedule memiliki maksimal satu Attendance.
- Employee memiliki banyak Leave Requests.
- Leave Type digunakan banyak Leave Requests.
- User membuat banyak Tasks.
- Task memiliki banyak Task Assignments.
- Employee menerima banyak Task Assignments.
- Task Assignment memiliki banyak Attachments.
- Task Assignment memiliki banyak Comments.
- Employee memiliki banyak Performance Reviews.
- Performance Review memiliki banyak Review Items.
- User menerima banyak Notifications.
- User dapat membuat banyak Audit Logs.

### 4.4 ERD

erDiagram
    COMPANIES ||--o{ USERS : has
    ROLES ||--o{ USERS : assigns
    COMPANIES ||--o{ DEPARTMENTS : has
    COMPANIES ||--o{ POSITIONS : defines
    COMPANIES ||--o{ WORK_LOCATIONS : owns

    USERS ||--o| EMPLOYEES : account
    DEPARTMENTS ||--o{ EMPLOYEES : contains
    POSITIONS ||--o{ EMPLOYEES : assigns
    EMPLOYEES ||--o{ EMPLOYEES : supervises

    EMPLOYEES ||--o{ SCHEDULES : receives
    SHIFTS ||--o{ SCHEDULES : defines
    WORK_LOCATIONS ||--o{ SCHEDULES : hosts
    SCHEDULES ||--o| ATTENDANCE : records
    SCHEDULES ||--o{ SCHEDULE_HISTORIES : changes

    EMPLOYEES ||--o{ ATTENDANCE_CORRECTIONS : requests
    ATTENDANCE ||--o{ ATTENDANCE_CORRECTIONS : has

    EMPLOYEES ||--o{ LEAVE_REQUESTS : submits
    LEAVE_TYPES ||--o{ LEAVE_REQUESTS : classifies

    USERS ||--o{ TASKS : creates
    TASKS ||--o{ TASK_ASSIGNMENTS : has
    EMPLOYEES ||--o{ TASK_ASSIGNMENTS : receives
    TASK_ASSIGNMENTS ||--o{ TASK_ATTACHMENTS : has
    TASK_ASSIGNMENTS ||--o{ TASK_COMMENTS : has

    EMPLOYEES ||--o{ PERFORMANCE_REVIEWS : receives
    PERFORMANCE_REVIEWS ||--o{ PERFORMANCE_REVIEW_ITEMS : contains
    PERFORMANCE_CRITERIA ||--o{ PERFORMANCE_REVIEW_ITEMS : evaluates

    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ AUDIT_LOGS : performs

### 4.5 Database Constraints

Index yang direkomendasikan:

- users.email UNIQUE
- employees(company_id, employee_code) UNIQUE
- departments(company_id, name) UNIQUE
- schedules(employee_id, start_at, end_at)
- schedules(company_id, work_date, status)
- attendance.schedule_id UNIQUE
- attendance(employee_id, check_in_at)
- leave_requests(employee_id, start_date, end_date, status)
- task_assignments(task_id, employee_id) UNIQUE
- notifications(user_id, read_at)

Aturan:

- Foreign key harus memiliki tipe yang sesuai.
- Jangan menghapus transaksi historis melalui cascade delete.
- Gunakan transaction untuk proses yang mengubah beberapa tabel.
- Validasi overlap jadwal dilakukan melalui service dan locking.
- Unique index tidak menggantikan validasi business logic.

## 5. AUTHORIZATION DESIGN

### 5.1 Access Matrix

| Module | Owner | HR/Admin | Supervisor | Employee |
|---|---|---|---|---|
| Company | Full | Limited | No | No |
| Users | Full | Permission | No | No |
| Employees | Full | CRUD | Team Read | Self |
| Departments | Full | CRUD | Read | No |
| Positions | Full | CRUD | Read | No |
| Work Locations | Full | CRUD | Team Read | Assigned |
| Shifts | Full | CRUD | Read | Own Schedule |
| Schedules | Full | CRUD | Team Read | Own |
| Attendance | Full | Manage | Team Read | Own |
| Tasks | Full | Limited Read | Team CRUD | Assigned |
| Leave | Full | Manage | Approve if assigned | Own |
| Performance | Full | Manage/Read | Team Review | Own |
| Reports | Full | Permission | Team Reports | Own Summary |
| Audit Logs | Full | Limited Read | No | No |

### 5.2 Authorization Rules

- Gunakan Laravel Policies.
- Gunakan middleware untuk role dan permission.
- Query harus dibatasi company_id.
- Supervisor hanya dapat mengakses relasi timnya.
- Employee hanya dapat mengakses resource miliknya.
- Jangan mempercayai employee_id dari client.
- Jangan mempercayai company_id dari client.
- Jangan mempercayai role dari client.

### 5.3 IDOR Prevention

Setiap endpoint detail harus memeriksa kepemilikan resource.

Contoh:
Employee A tidak boleh membuka:

GET /api/v1/employees/ID_MILIK_EMPLOYEE_B

meskipun Employee A mengetahui ID tersebut.

Pemeriksaan harus dilakukan di backend.

## 6. REST API DESIGN

### 6.1 API Standards

Base URL local:

http://127.0.0.1:8000/api/v1

Prefix:

/api/v1

Content-Type:

application/json

Authentication:

Authorization: Bearer {token}

Standar:

- JSON response.
- Pagination server-side.
- Validasi melalui Form Request.
- API Resource untuk response.
- Waktu menggunakan ISO 8601.
- Error response konsisten.
- Endpoint terlindungi menggunakan Sanctum.

### 6.2 Standard Success Response

{
  "success": true,
  "message": "Data berhasil diambil",
  "data": {},
  "meta": {}
}

### 6.3 Standard Error Response

{
  "success": false,
  "message": "Data tidak valid",
  "errors": {
    "email": [
      "Format email tidak valid."
    ]
  }
}

### 6.4 HTTP Status Codes

| Status | Meaning |
|---|---|
| 200 | Success |
| 201 | Created |
| 204 | No Content |
| 400 | Bad Request |
| 401 | Unauthorized |
| 403 | Forbidden |
| 404 | Not Found |
| 409 | Conflict |
| 422 | Validation Error |
| 429 | Too Many Requests |
| 500 | Internal Server Error |

### 6.5 Authentication Endpoints

| Method | Endpoint |
|---|---|
| POST | /auth/login |
| POST | /auth/logout |
| GET | /auth/me |
| POST | /auth/forgot-password |
| POST | /auth/reset-password |
| PUT | /profile |
| PUT | /profile/password |

### 6.6 Employee Endpoints

| Method | Endpoint |
|---|---|
| GET | /employees |
| POST | /employees |
| GET | /employees/{id} |
| PUT | /employees/{id} |
| POST | /employees/{id}/deactivate |
| GET | /departments |
| POST | /departments |
| PUT | /departments/{id} |
| DELETE | /departments/{id} |
| GET | /positions |
| POST | /positions |
| GET | /work-locations |
| POST | /work-locations |

### 6.7 Shift and Schedule Endpoints

| Method | Endpoint |
|---|---|
| GET | /shifts |
| POST | /shifts |
| PUT | /shifts/{id} |
| DELETE | /shifts/{id} |
| GET | /schedules |
| POST | /schedules |
| GET | /schedules/{id} |
| PUT | /schedules/{id} |
| POST | /schedules/{id}/publish |
| POST | /schedules/{id}/cancel |
| GET | /my/schedules |
| GET | /team/schedules |

### 6.8 Attendance Endpoints

| Method | Endpoint |
|---|---|
| POST | /attendance/check-in |
| POST | /attendance/check-out |
| GET | /attendance/me |
| GET | /attendance |
| POST | /attendance/{id}/corrections |
| POST | /attendance-corrections/{id}/approve |
| POST | /attendance-corrections/{id}/reject |

Check-in payload:

{
  "schedule_id": 101,
  "latitude": -7.2575,
  "longitude": 112.7521,
  "accuracy_m": 12.5
}

Client tidak mengirim waktu resmi absensi.
Server membuat timestamp ketika request diproses.

### 6.9 Task Endpoints

| Method | Endpoint |
|---|---|
| GET | /tasks |
| POST | /tasks |
| GET | /tasks/{id} |
| PUT | /tasks/{id} |
| POST | /tasks/{id}/assignments |
| GET | /my/tasks |
| POST | /task-assignments/{id}/start |
| POST | /task-assignments/{id}/submit |
| POST | /task-assignments/{id}/approve |
| POST | /task-assignments/{id}/request-revision |
| POST | /task-assignments/{id}/attachments |
| GET | /task-assignments/{id}/comments |
| POST | /task-assignments/{id}/comments |

### 6.10 Leave Endpoints

| Method | Endpoint |
|---|---|
| GET | /leave-types |
| GET | /leave-requests |
| POST | /leave-requests |
| GET | /leave-requests/{id} |
| POST | /leave-requests/{id}/approve |
| POST | /leave-requests/{id}/reject |
| POST | /leave-requests/{id}/cancel |

### 6.11 Dashboard and Reporting Endpoints

| Method | Endpoint |
|---|---|
| GET | /dashboard/owner |
| GET | /dashboard/hr |
| GET | /dashboard/supervisor |
| GET | /dashboard/employee |
| GET | /reports/attendance |
| GET | /reports/schedules |
| GET | /reports/tasks |
| GET | /reports/performance |
| GET | /notifications |
| POST | /notifications/{id}/read |
| POST | /notifications/read-all |

## 7. CRITICAL BUSINESS LOGIC

### 7.1 Geofence Calculation

Backend harus menghitung jarak menggunakan Haversine.

Input:

- Latitude perangkat.
- Longitude perangkat.
- Latitude lokasi kerja.
- Longitude lokasi kerja.

Backend mengambil koordinat lokasi kerja dari database.

Jangan menerima radius lokasi kerja dari client sebagai sumber
kebenaran.

Pseudocode:

distance = haversine(
    device_latitude,
    device_longitude,
    work_location_latitude,
    work_location_longitude
)

if accuracy_m > configured_accuracy_limit:
    reject_request

if distance > attendance_radius_m:
    reject_request

otherwise:
    continue_attendance_validation

Simpan:

- Koordinat perangkat.
- Accuracy GPS.
- Jarak dari lokasi kerja.
- Timestamp server.

Geofence bukan jaminan anti-spoofing sempurna.
Jangan menyatakan bahwa GPS sepenuhnya mencegah kecurangan.

### 7.2 Schedule Conflict

Konflik:

existing.start_at < new.end_at
AND
existing.end_at > new.start_at

Hanya jadwal aktif yang relevan yang diperiksa.
Jadwal cancelled tidak boleh dianggap sebagai jadwal aktif.

Pemeriksaan harus mempertimbangkan request bersamaan.
Gunakan transaction dan locking yang sesuai.

### 7.3 Overnight Shift

Contoh:

work_date = 2026-12-10
start_at = 2026-12-10 22:00:00
end_at = 2026-12-11 06:00:00

Check-out harus terhubung dengan schedule_id yang sama.

### 7.4 Late Detection

late = check_in_at >
       scheduled_start + grace_period_minutes

Perhitungan menggunakan waktu server.

### 7.5 Idempotency

Check-in dan check-out dapat dikirim ulang akibat gangguan jaringan.

Backend harus memastikan retry tidak menghasilkan record ganda.

Gunakan kombinasi:

- Unique constraint.
- Status validation.
- Transaction.
- Idempotency key apabila dibutuhkan.

### 7.6 Task State Transition

todo
  -> in_progress
  -> submitted
  -> approved

Jika direvisi:

submitted
  -> revision_requested
  -> in_progress
  -> submitted

Transisi tidak sah harus ditolak backend.

### 7.7 Leave State Transition

pending
  -> approved

pending
  -> rejected

pending
  -> cancelled

Keputusan harus disertai reviewer dan timestamp.

## 8. SECURITY DESIGN

### 8.1 Authentication Security

- Hash password menggunakan mekanisme Laravel.
- Gunakan Sanctum.
- Terapkan rate limiting.
- Cabut token ketika logout.
- Jangan mengembalikan password dalam API response.

### 8.2 API Security

- Gunakan HTTPS pada production.
- Validasi seluruh request.
- Terapkan Policy.
- Batasi query berdasarkan company_id.
- Hindari mass assignment yang tidak terkontrol.
- Jangan mengembalikan stack trace pada production.

### 8.3 File Upload Security

- Validasi MIME type.
- Validasi ukuran file.
- Gunakan nama file acak.
- Simpan file di private storage.
- Jangan percaya ekstensi dari client.
- Download file melalui endpoint terotorisasi.

### 8.4 Location Privacy

- Lokasi hanya diambil ketika diperlukan untuk absensi.
- Jangan melakukan tracking terus-menerus.
- Batasi akses koordinat presisi.
- Tentukan masa retensi.
- Jangan tampilkan koordinat karyawan kepada role yang tidak berwenang.

### 8.5 Audit Logging

Catat aktivitas:

- Login/logout penting.
- Perubahan data karyawan.
- Perubahan jadwal.
- Publikasi jadwal.
- Koreksi absensi.
- Persetujuan cuti.
- Perubahan status tugas.
- Perubahan permission.

Jangan mencatat password atau token.

## 9. FLUTTER APPLICATION DESIGN

### 9.1 State Management

Gunakan Riverpod.

Pisahkan:

- Authentication state.
- User profile state.
- Dashboard state.
- Feature data state.
- Form state.

Jangan menempatkan seluruh state aplikasi dalam satu provider besar.

### 9.2 API Client

Dio digunakan untuk seluruh request API.

Dio client bertanggung jawab untuk:

- Base URL.
- Timeout.
- JSON handling.
- Authorization header.
- Error handling.
- Logging pada development.
- Interceptor.

Token harus dibaca dari secure storage.

### 9.3 Routing

GoRouter digunakan untuk navigasi.

Route harus memiliki guard berdasarkan:

- Authentication status.
- User role.
- Permission.

Jangan hanya mengandalkan redirect frontend untuk keamanan.

### 9.4 Repository Pattern

Page tidak boleh melakukan request HTTP secara langsung.

Alur:

Page
-> Provider / Notifier
-> Repository
-> Dio
-> Laravel API

Response:

Laravel API
-> Repository
-> Model mapping
-> Provider
-> Page

### 9.5 UI State

Setiap halaman yang mengambil data harus mendukung:

- Initial.
- Loading.
- Success.
- Empty.
- Error.
- Offline.
- Permission denied.
- Validation error.

## 10. NOTIFICATION DESIGN

MVP menggunakan database notifications.

Proses:

1. Event bisnis terjadi.
2. Backend menentukan penerima.
3. Notification dibuat.
4. Flutter mengambil notifikasi.
5. Pengguna membuka notifikasi.
6. Status read diperbarui.

FCM ditambahkan setelah alur inti stabil.

## 11. DASHBOARD DATA DESIGN

Dashboard tidak boleh menggunakan angka statis.

Semua angka harus dihitung dari data aktual.

Owner:
- Active employees.
- Attendance summary.
- Late employees.
- Today's schedules.
- Active tasks.
- Department summary.

HR:
- Employee count.
- Draft schedules.
- Pending leave.
- Attendance summary.

Supervisor:
- Team count.
- Team attendance.
- Active tasks.
- Pending task reviews.

Employee:
- Today's schedule.
- Attendance status.
- Active assignments.
- Leave status.
- Personal performance summary.

Semua query mengikuti authorization scope.

## 12. LOCAL DEVELOPMENT ENVIRONMENT

### 12.1 Laragon

Database:

crewsync_db

Contoh .env:

APP_NAME=CrewSync
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=crewsync_db
DB_USERNAME=root
DB_PASSWORD=

Konfigurasi tersebut merupakan contoh instalasi lokal.
Jangan menggunakan APP_DEBUG=true pada production.

### 12.2 Laravel Setup

1. Install PHP dan Composer.
2. Install Laravel.
3. Buat database crewsync_db.
4. Konfigurasi .env.
5. Jalankan migration.
6. Jalankan seeder.
7. Jalankan Laravel server.
8. Uji endpoint melalui Postman.

### 12.3 Flutter Setup

1. Buat project Flutter.
2. Pasang Riverpod.
3. Pasang Dio.
4. Pasang GoRouter.
5. Pasang secure storage.
6. Buat environment configuration.
7. Hubungkan API.
8. Uji pada Android device.

### 12.4 Physical Device Connection

Jika Flutter dijalankan pada ponsel fisik:

- Gunakan IP LAN komputer sebagai base URL.
- Pastikan ponsel dan komputer berada pada jaringan yang sama.
- Pastikan firewall mengizinkan koneksi.
- Jangan menggunakan 127.0.0.1 dari ponsel untuk menunjuk komputer.

Jika menggunakan emulator, gunakan alamat host yang sesuai
dengan emulator.

Production harus menggunakan HTTPS.

MySQL tidak boleh dibuka langsung ke internet.

## 13. TESTING STRATEGY

### 13.1 Backend Tests

- Login valid.
- Login invalid.
- Logout.
- Role authorization.
- Employee CRUD.
- Schedule conflict.
- Schedule publishing.
- Geofence validation.
- Check-in.
- Check-out.
- Attendance retry.
- Task state transition.
- Leave approval.
- File upload.
- Report access scope.

### 13.2 Flutter Tests

- Login page.
- Role-based navigation.
- Dashboard loading.
- Dashboard error.
- Employee form validation.
- Schedule list.
- Attendance permission.
- Attendance result.
- Task submission.
- Leave submission.

### 13.3 Integration Test

Skenario:

1. HR membuat employee.
2. HR membuat shift.
3. HR membuat jadwal.
4. HR mempublikasikan jadwal.
5. Employee melihat jadwal.
6. Employee melakukan check-in.
7. Employee melakukan check-out.
8. Supervisor membuat tugas.
9. Employee menyelesaikan tugas.
10. Supervisor melakukan review.
11. Employee mengajukan cuti.
12. Approver memproses cuti.
13. HR melihat laporan.
14. Employee mencoba mengakses data orang lain.
15. Backend menolak akses tidak sah.

## 14. IMPLEMENTATION ROADMAP

Sprint 0 - Foundation
- Setup repository.
- Setup Laravel.
- Setup Flutter.
- Setup MySQL.
- Setup environment.

Sprint 1 - Authentication
- Login.
- Logout.
- Profile.
- Sanctum.
- Role.

Sprint 2 - Organization
- Company.
- Department.
- Position.
- Work Location.
- Employee.

Sprint 3 - Scheduling
- Shift.
- Schedule.
- Calendar.
- Conflict validation.
- Publish workflow.

Sprint 4 - Attendance
- GPS.
- Geofence.
- Check-in.
- Check-out.
- History.

Sprint 5 - Task Management
- Task.
- Assignment.
- Attachment.
- Review.

Sprint 6 - Leave Management
- Leave type.
- Request.
- Approval.
- History.

Sprint 7 - Dashboard and Reports
- Dashboard per role.
- Reports.
- Notifications.

Sprint 8 - Stabilization
- Testing.
- Security review.
- Bug fixing.
- Deployment preparation.

## 15. AI CODING AGENT RULES

AI coding agent wajib:

1. Membaca PRD dan UI/UX Specification sebelum implementasi.
2. Mengikuti struktur folder yang ditetapkan.
3. Menggunakan Laravel sebagai sumber business logic.
4. Menggunakan MySQL sebagai database utama.
5. Menggunakan Riverpod untuk state management.
6. Menggunakan Dio untuk HTTP.
7. Menggunakan GoRouter untuk routing.
8. Tidak membuat mock API untuk menggantikan backend final.
9. Tidak membuat data statis pada dashboard final.
10. Tidak mengabaikan authorization.
11. Tidak mengubah skema database tanpa memperbarui dokumentasi.
12. Membuat migration untuk perubahan database.
13. Membuat test untuk business logic penting.
14. Tidak mengubah teknologi tanpa persetujuan.
15. Tidak mengerjakan seluruh modul sekaligus tanpa pengujian bertahap.

## 16. DEFINITION OF DONE

Implementasi dianggap selesai apabila:

- Migration berhasil.
- Seeder berjalan.
- Endpoint berfungsi.
- Authorization benar.
- Flutter terhubung ke API.
- UI mengikuti UI/UX Specification.
- Loading dan error state tersedia.
- Test relevan berhasil.
- Tidak ada data lintas pengguna yang bocor.
- Dokumentasi diperbarui.