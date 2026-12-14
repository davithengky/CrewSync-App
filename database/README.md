# CrewSync Database

Skema MySQL untuk aplikasi CrewSync (Flutter frontend). Disusun dari audit
kontrak API di `frontend/lib/core/network/mock/` sehingga nama kolom, enum,
dan relasi sama persis dengan yang dikirim/diterima aplikasi.

- **Server**: MySQL 8.4.3 (Laragon) — `D:\laragon`
- **Database**: `crewsync_db`
- **Engine**: InnoDB, charset `utf8mb4`, collation `utf8mb4_unicode_ci`
- **Zona waktu**: `+07:00`

## File

| File | Isi |
|---|---|
| `01_schema.sql` | Membuat database + 24 tabel, 35 foreign key, index |
| `02_seed.sql` | Data demo (akun, jadwal, absensi, tugas, cuti, notifikasi, kinerja, audit) |
| `03_views.sql` | 5 view untuk dashboard & modul laporan |
| `04_verify.sql` | Pemeriksaan integritas & contoh query laporan |

## Cara Import

### Opsi 1 — HeidiSQL (bawaan Laragon)

1. Buka Laragon → **Start All** (MySQL harus jalan).
2. Buka **HeidiSQL** → New session → host `127.0.0.1`, user `root`, password kosong.
3. Menu **File → Run SQL file** → pilih `01_schema.sql`.
4. Refresh daftar database, klik kanan `crewsync_db` → **Run SQL file** → `02_seed.sql`, lalu `03_views.sql`.
5. Untuk cek: jalankan `04_verify.sql`.

### Opsi 2 — Command line

```powershell
$mysql = "D:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe"

& $mysql -u root < 01_schema.sql
& $mysql -u root crewsync_db < 02_seed.sql
& $mysql -u root crewsync_db < 03_views.sql
& $mysql -u root crewsync_db < 04_verify.sql
```

> `01_schema.sql` memakai `DROP DATABASE IF EXISTS crewsync_db`, jadi aman
> dijalankan ulang kapan saja. Database lain di Laragon tidak disentuh.

## Akun Demo

Semua password: `password123` (bcrypt)

| Peran | Email |
|---|---|
| Owner | `owner@crewsync.id` |
| HR / Admin | `hr@crewsync.id` |
| Supervisor (boleh approve cuti) | `supervisor@crewsync.id` |
| Supervisor gudang | `agus@crewsync.id` |
| Employee | `employee@crewsync.id` |
| Employee lain | `andi@`, `maya@`, `fajar@`, `putri@`, `hendra@` (nonaktif) |

## Struktur Tabel

### Master data
`departments`, `positions`, `work_locations`, `shifts`

### Auth & akses
- `users` — akun login **sekaligus** profil karyawan (`employee_code`, departemen,
  jabatan, lokasi kerja, atasan). Frontend memakai `employee_id == users.id`.
- `permissions`, `user_permissions` — permission granular (`leave.approve`,
  `employee.manage`, `schedule.manage`, `task.manage`, `reports.view`, `audit.view`).
- `password_reset_tokens`, `personal_access_tokens` (Sanctum).

### Penjadwalan
- `schedules` — `employee_id`, `shift_id`, `work_location_id`, `work_date`,
  `start_at`, `end_at`, status `draft|published|completed|cancelled`.
- `schedule_histories` — jejak perubahan jadwal.

### Absensi
- `attendances` — **unik per jadwal** (`schedule_id`), hanya berisi baris yang
  benar-benar check-in. Status `present|late|corrected`.
- `attendance_corrections` — pengajuan koreksi jam masuk/keluar.

Status `absent`, `incomplete`, dan `not_started` **tidak disimpan**; dihitung
dari jadwal lewat view `v_attendance_daily`.

### Tugas
- `tasks` — judul, deskripsi, prioritas, lokasi, deadline.
- `task_assignments` — unik per `(task_id, employee_id)`, status
  `todo|in_progress|submitted|approved|revision_requested`.
- `task_attachments` — bukti foto (`file_path`, `mime_type`, `file_size`).
- `task_comments`.

### Cuti
`leave_types`, `leave_requests` (kolom `days` dihitung otomatis dari tanggal).

### Notifikasi & audit
`notifications` (route disimpan di kolom JSON `data`), `audit_logs` (relasi
polimorfik `subject_type` + `subject_id`, tanpa FK).

### Kinerja
`performance_criteria` (bobot %), `performance_reviews`, `performance_review_items`.

## Relasi Utama

```
users ──< users              (supervisor_id, hierarki atasan)
users ──< schedules          (employee_id)
users ──< attendances        (employee_id)
users ──< task_assignments   (employee_id)
users ──< leave_requests     (employee_id)
users ──< performance_reviews (employee_id, reviewer_id)
users ──< notifications
users ──< audit_logs         (actor_id)
users >──< permissions       (user_permissions)

departments / positions / work_locations ──< users
work_locations ──< schedules, tasks
shifts ──< schedules

schedules ──1:0..1── attendances
attendances ──< attendance_corrections

tasks ──< task_assignments ──< task_attachments
                          └──< task_comments

leave_types ──< leave_requests
performance_reviews ──< performance_review_items >── performance_criteria
```

Aturan hapus:

- `CASCADE`: `schedule_histories`, `task_attachments`, `task_comments`,
  `user_permissions`, `performance_review_items`, `notifications`
- `RESTRICT`: jadwal, absensi, penugasan, cuti (menjaga histori)
- `SET NULL`: `audit_logs.actor_id`, `created_by`, `reviewed_by`

## View Laporan

| View | Dipakai untuk |
|---|---|
| `v_attendance_daily` | Rekap absensi harian + status turunan |
| `v_leave_summary` | Rekap cuti per karyawan |
| `v_task_productivity` | Produktivitas & completion rate tugas |
| `v_performance_scores` | Skor per kriteria + bobot |
| `v_dashboard_owner` | Ringkasan dashboard owner hari ini |

## Untuk Backend Laravel

Isi `.env`:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=crewsync_db
DB_USERNAME=root
DB_PASSWORD=
```

Karena skema ini sudah ada, backend bisa memakai `php artisan migrate`
dengan migration yang mencocokkan tabel di atas, atau langsung memakai
skema ini tanpa migration (cukup model Eloquent).

## Reset Database

```sql
DROP DATABASE crewsync_db;
```

lalu import ulang `01_schema.sql` → `02_seed.sql` → `03_views.sql`.
