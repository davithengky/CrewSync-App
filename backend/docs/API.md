# CrewSync REST API

Backend Laravel untuk aplikasi Flutter **CrewSync**. Kontrak JSON, status code,
dan aturan bisnis dibuat sama dengan mock API yang dipakai frontend sehingga
aplikasi hanya perlu mengganti sumber request.

- Base URL pengembangan: `http://127.0.0.1:8000/api/v1`
- Format: JSON (kecuali upload memakai `multipart/form-data`)
- Autentikasi: Bearer token Laravel Sanctum
- Zona waktu: `Asia/Jakarta`
- Locale tanggal: `id`

> **Jangan jalankan `php artisan migrate` atau `migrate:fresh`.**
> Skema database dibuat dari `database/01_schema.sql` – `04_verify.sql` yang
> sudah menjadi acuan proyek. Migration bawaan Laravel sudah dihapus agar tidak
> menimpa data demo.

---

## 1. Envelope respons

Sukses:

```json
{
  "success": true,
  "message": "Login berhasil",
  "data": { },
  "meta": {}
}
```

Gagal:

```json
{
  "success": false,
  "message": "Data tidak valid",
  "errors": {
    "email": ["Email wajib diisi."]
  },
  "code": "opsional_kode_mesin"
}
```

- `meta` selalu objek. Untuk daftar berisi `page`, `per_page`, `total`,
  `last_page` (beberapa endpoint menambah `summary` atau `unread_count`).
- `errors` hanya muncul pada validasi (422) atau kesalahan tertentu.
- `code` hanya muncul untuk kasus bisnis tertentu, misalnya
  `schedule_conflict`, `outside_geofence`, `already_checked_in`.

Status yang dipakai: `200`, `201`, `401`, `403`, `404`, `409`, `422`, `500`.

## 2. Autentikasi

```http
POST /auth/login
Content-Type: application/json

{ "email": "owner@crewsync.id", "password": "password123" }
```

Respons berisi `data.token` dan `data.user`. Kirim token pada setiap request:

```http
Authorization: Bearer <token>
Accept: application/json
```

Endpoint publik: `POST /auth/login`, `POST /auth/forgot-password`,
`POST /auth/reset-password`. Endpoint lain wajib token.

Akun demo (password `password123`):

| Email | Role |
| --- | --- |
| `owner@crewsync.id` | owner |
| `hr@crewsync.id` | hr |
| `supervisor@crewsync.id` | supervisor |
| `employee@crewsync.id` | employee |
| `agus@crewsync.id`, `andi@crewsync.id`, `maya@crewsync.id`, `fajar@crewsync.id`, `putri@crewsync.id` | employee/supervisor |
| `hendra@crewsync.id` | nonaktif |

### Scope data (RBAC)

| Role | Cakupan |
| --- | --- |
| `owner`, `hr` | semua karyawan |
| `supervisor` | bawahan langsung (`users.supervisor_id`) saja |
| `employee` | dirinya sendiri |

Supervisor hanya dapat menyetujui cuti/koreksi bila memiliki permission
`leave.approve`. Peninjau tidak dapat menyetujui pengajuannya sendiri.

## 3. Daftar endpoint

### Akun

| Method | Path | Akses | Keterangan |
| --- | --- | --- | --- |
| POST | `/auth/login` | publik | Login, menghasilkan token |
| POST | `/auth/logout` | semua | Hapus token aktif |
| GET | `/auth/me` | semua | Profil pengguna saat ini |
| POST | `/auth/forgot-password` | publik | Kirim tautan reset (respons generik) |
| POST | `/auth/reset-password` | publik | Reset dengan `email`, `token`, `password`, `password_confirmation` |
| PUT | `/profile` | semua | Ubah `name`, `phone` |
| PUT | `/profile/password` | semua | `current_password`, `password`, `password_confirmation` |

### Karyawan

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/employees` | owner, hr, supervisor |
| GET | `/employees/{id}` | sesuai scope |
| POST | `/employees` | owner, hr |
| PUT | `/employees/{id}` | owner, hr |
| POST | `/employees/{id}/deactivate` | owner, hr |

Query daftar: `search`, `department_id`, `position_id`, `status=active|inactive`,
`active=1`, `page`, `per_page`. Karyawan baru otomatis memakai password
`password123` dan permission `leave.approve` untuk role non-employee.

### Data master

`departments`, `positions`, `work-locations`, `shifts`.

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/{master}` | semua (authenticated) |
| POST | `/{master}` | owner, hr |
| PUT | `/{master}/{id}` | owner, hr |
| DELETE | `/{master}/{id}` | owner, hr |

Query: `search`, `active=1`. Respons departemen/posisi/lokasi menyertakan
`employees_count` dan `is_active`. Shift memakai format `HH:mm`.

Penghapusan ditolak (409) bila data masih dipakai karyawan/jadwal; nonaktifkan
lewat `PUT` dengan `is_active: false` agar histori tetap aman.

### Jadwal

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/schedules` | owner, hr |
| GET | `/team/schedules` | owner, hr, supervisor |
| GET | `/my/schedules` | semua (milik sendiri, tanpa draft) |
| GET | `/schedules/{id}` | sesuai scope |
| POST | `/schedules` | owner, hr |
| PUT | `/schedules/{id}` | owner, hr |
| POST | `/schedules/{id}/publish` | owner, hr |
| POST | `/schedules/{id}/cancel` | owner, hr |
| DELETE | `/schedules/{id}` | owner, hr (draft saja) |

Body simpan/ubah:

```json
{
  "employee_id": 5,
  "shift_id": 1,
  "work_location_id": 1,
  "work_date": "2027-02-10",
  "start_time": "08:00",
  "end_time": "16:00",
  "notes": "opsional",
  "reason": "opsional, khusus ubah"
}
```

Server menghitung `start_at`/`end_at` (shift lintas tengah malam ditambah satu
hari). Jadwal yang bertabrakan ditolak `409` dengan `code: schedule_conflict`.

Query daftar: `from`, `to`, `date`, `employee_id`, `location_id`,
`department_id`, `status`, `page`, `per_page`.

### Absensi

| Method | Path | Akses |
| --- | --- | --- |
| POST | `/attendance/check-in` | karyawan pemilik jadwal |
| POST | `/attendance/check-out` | karyawan pemilik jadwal |
| GET | `/attendance/me` | semua |
| GET | `/attendance` | owner, hr, supervisor |
| GET | `/attendance/{id}` | sesuai scope |
| POST | `/attendance/{id}/corrections` | pemilik absensi |

Body check-in/out:

```json
{
  "schedule_id": 68,
  "latitude": -7.2622,
  "longitude": 112.7402,
  "accuracy_m": 12
}
```

Aturan:

- Jadwal harus `published` dan milik pengguna.
- Check-in dibuka 60 menit sebelum `start_at`, ditutup pada `end_at`.
- Akurasi GPS maksimal 50 m dan jarak ke lokasi kerja tidak boleh melebihi
  `attendance_radius_m`.
- Terlambat bila melewati `start_at + grace_period_minutes`.
- Check-out hanya setelah check-in dan belum pernah check-out.

Kode error penting: `no_active_schedule`, `too_early`, `schedule_ended`,
`already_checked_in`, `not_checked_in`, `already_checked_out`, `low_accuracy`,
`outside_geofence`.

### Koreksi absensi

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/attendance-corrections` | sesuai scope |
| GET | `/attendance-corrections/{id}` | pemilik / peninjau |
| POST | `/attendance-corrections/{id}/approve` | peninjau |
| POST | `/attendance-corrections/{id}/reject` | peninjau |

Query: `mine=1`, `attendance_id`, `status`. Satu absensi hanya boleh memiliki
satu koreksi `pending`. Penolakan wajib `review_note`. Persetujuan mengubah
absensi menjadi `corrected` dan memakai jam yang diajukan.

### Tugas

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/tasks` | sesuai scope |
| GET | `/my/tasks` | semua (milik sendiri) |
| GET | `/tasks/{id}` | sesuai scope |
| POST | `/tasks` | owner, supervisor |
| PUT | `/tasks/{id}` | owner, supervisor |
| POST | `/tasks/{id}/assignments` | owner, supervisor |
| POST | `/task-assignments/{id}/start` | penerima tugas |
| POST | `/task-assignments/{id}/submit` | penerima tugas |
| POST | `/task-assignments/{id}/approve` | owner / supervisor atasan |
| POST | `/task-assignments/{id}/request-revision` | owner / supervisor atasan |
| GET/POST | `/task-assignments/{id}/comments` | sesuai scope |
| POST | `/task-assignments/{id}/attachments` | penerima tugas |
| GET | `/task-attachments/{id}` | pemilik / peninjau |
| DELETE | `/task-attachments/{id}` | penerima tugas |

Body tugas:

```json
{
  "title": "Cek stok display",
  "description": "opsional",
  "priority": "low|medium|high|urgent",
  "due_at": "2026-12-20T17:00:00+07:00",
  "work_location_id": 1,
  "employee_ids": [5, 6]
}
```

Transisi status: `todo → in_progress → submitted → approved`, dengan
`revision_requested` yang dapat dimulai ulang. Submit wajib memiliki minimal
satu bukti. Transisi tidak valid menghasilkan `422` dengan
`code: invalid_transition`.

Upload bukti: field `file`, JPG/PNG/WEBP, maksimal 5 MB. Unduh bukti
mengembalikan base64 pada `data.bytes`.

### Cuti / izin

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/leave-types` | semua |
| GET | `/leave-requests` | sesuai scope |
| POST | `/leave-requests` | semua (untuk diri sendiri) |
| GET | `/leave-requests/{id}` | pemilik / peninjau |
| POST | `/leave-requests/{id}/approve` | peninjau |
| POST | `/leave-requests/{id}/reject` | peninjau |
| POST | `/leave-requests/{id}/cancel` | pemilik, status pending |

Body (multipart bila ada lampiran): `leave_type_id`, `start_date`, `end_date`,
`reason`, `attachment` (field opsional/wajib sesuai jenis cuti).

Query: `mine=1`, `status`, `leave_type_id`, `from`, `to`. Penolakan wajib
`review_note`. Hanya pengajuan `pending` yang dapat diproses/dibatalkan.

### Notifikasi

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/notifications` | semua (milik sendiri) |
| POST | `/notifications/{id}/read` | pemilik |
| POST | `/notifications/read-all` | semua |

Meta daftar menyertakan `unread_count`.

### Dashboard

`GET /dashboard/{owner|hr|supervisor|employee}` – hanya untuk role yang sama.
Bentuk payload berbeda per role dan mengikuti kontrak mock:

- owner: total/aktif karyawan, kehadiran hari ini, jadwal, status tugas,
  ringkasan per departemen, aktivitas terbaru.
- hr: total karyawan, jadwal hari ini/draft, cuti pending, statistik absensi.
- supervisor: jumlah tim, kehadiran, tugas aktif, tugas menunggu review,
  cuti pending (bila berwenang).
- employee: tugas aktif/revisi, deadline terdekat, ringkasan cuti, nilai
  kinerja terakhir, persentase kehadiran.

### Kinerja

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/performance/criteria` | semua |
| GET | `/performance/reviews` | sesuai scope |
| POST | `/performance/reviews` | owner, hr, supervisor |

Body review:

```json
{
  "employee_id": 5,
  "period_start": "2026-10-01",
  "period_end": "2026-12-31",
  "comments": "opsional",
  "items": [
    { "criteria_id": 1, "score": 85 }
  ]
}
```

Semua kriteria wajib dinilai; skor 0–100. Total dihitung dari rata-rata
tertimbang `weight`. Penilai tidak boleh menilai dirinya sendiri.

### Laporan & audit

| Method | Path | Akses |
| --- | --- | --- |
| GET | `/reports/attendance` | owner, hr, supervisor |
| GET | `/reports/schedules` | owner, hr, supervisor |
| GET | `/reports/tasks` | owner, hr, supervisor |
| GET | `/reports/leave` | owner, hr, supervisor |
| GET | `/reports/performance` | owner, hr, supervisor |
| GET | `/audit-logs` | owner, hr |

Query laporan: `from`, `to`, `department_id`, `location_id`, `employee_id`,
`status`, `page`, `per_page`. Respons:

```json
{
  "summary": [{ "label": "Total jadwal", "value": 30 }],
  "chart": { "type": "donut", "items": [{ "label": "Tepat waktu", "value": 15 }] },
  "columns": ["Karyawan", "Tanggal", "Shift", "Masuk", "Pulang", "Status"],
  "rows": [["Dewi Lestari", "14 Des 2026", "Morning", "08:00", "16:00", "Present"]]
}
```

## 4. Upload

- Bukti tugas: `multipart/form-data`, field `file`.
- Lampiran cuti: `multipart/form-data`, field `attachment`.
- Format JPG/JPEG/PNG/WEBP, maksimal 5 MB.
- File disimpan di `storage/app/public` dan ditautkan lewat
  `php artisan storage:link` (symlink `public/storage`).

## 5. CORS

`config/cors.php` mengizinkan `api/*` dan `storage/*` dari origin mana pun
untuk pengembangan (Flutter Web berjalan pada port acak). Persempit
`allowed_origins` sebelum produksi.

## 6. Menjalankan & menguji

```powershell
cd backend
php artisan serve --host=127.0.0.1 --port=8000
```

Uji cepat:

```powershell
curl.exe -s http://127.0.0.1:8000/api/v1/auth/login `
  -H "Content-Type: application/json" `
  -d "{\"email\":\"owner@crewsync.id\",\"password\":\"password123\"}"
```

Frontend Flutter Web:

```powershell
cd frontend
flutter run -d chrome `
  --dart-define=USE_MOCK_API=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Android emulator memakai `http://10.0.2.2:8000/api/v1`; HP fisik memakai IP LAN
komputer dan `php artisan serve --host=0.0.0.0`.
