# CrewSync-App

Monorepo **CrewSync** — aplikasi manajemen tenaga kerja (workforce management) untuk mengelola karyawan, jadwal shift, absensi berbasis lokasi, tugas lapangan, cuti, dan penilaian kinerja.

Aplikasi ini terdiri dari **Frontend Flutter** (Android, iOS, Web, Desktop), **Backend REST API Laravel 13**, dan **Database MySQL (`crewsync_db`)**. Secara default frontend memakai mock API agar mudah dicoba tanpa server, tetapi dapat langsung dihubungkan ke backend Laravel dan database MySQL asli.

## Struktur Repo

```
CrewSync-App/
├── frontend/      → Aplikasi Flutter (Web, Android, iOS, Desktop)
├── backend/       → REST API Laravel 13 (`/api/v1`, Sanctum Bearer Auth)
└── database/      → Skema SQL, data seed demo, views, dan verifikasi (`crewsync_db`)
```

## Fitur

| Modul | Cakupan |
|-------|---------|
| Auth & Profil | Login, sesi tersimpan aman, profil pengguna, ganti password |
| Karyawan | Daftar karyawan, tambah/ubah/nonaktifkan, filter & pencarian |
| Organisasi | Departemen, jabatan, lokasi kerja, dan shift |
| Jadwal | Penjadwalan shift per karyawan dengan tampilan kalender |
| Absensi | Check-in/check-out berbasis GPS, validasi radius, pengajuan koreksi |
| Tugas | Penugasan tugas, unggah bukti foto, alur review |
| Cuti | Pengajuan cuti, lampiran, persetujuan atasan/HR |
| Kinerja | Penilaian kinerja periodik dan skor |
| Dashboard | Ringkasan KPI per peran (owner, HR, supervisor, employee) |
| Notifikasi | Pusat notifikasi dengan status baca |
| Laporan | Filter laporan dan tampilan rekap |
| Audit Log | Riwayat aktivitas untuk administrator |

Hak akses dibagi 4 peran: **owner**, **HR**, **supervisor**, dan **employee**.

---

## Cara Menjalankan dengan Database Asli (Laravel + MySQL + Flutter)

### 1. Siapkan Database MySQL

Pastikan MySQL (misal via Laragon) sudah aktif, lalu impor file SQL dari folder `database/`:

```powershell
# Contoh memakai MySQL dari Laragon
$mysql = "D:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe"
& $mysql -uroot -e "CREATE DATABASE IF NOT EXISTS crewsync_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
& $mysql -uroot crewsync_db < "database\01_schema.sql"
& $mysql -uroot crewsync_db < "database\02_seed.sql"
& $mysql -uroot crewsync_db < "database\03_views.sql"
& $mysql -uroot crewsync_db < "database\04_verify.sql"
```

> **Penting:** Jangan menjalankan `php artisan migrate`, `migrate:fresh`, atau `db:seed` karena skema dan data demo berasal dari folder `database/`.

### 2. Jalankan Backend Laravel

Masuk ke folder `backend` dan siapkan `.env` (jika belum ada, salin `.env.example` ke `.env`, lalu sesuaikan `DB_DATABASE=crewsync_db`):

```powershell
cd backend
composer install
php artisan key:generate
php artisan storage:link
```

Jalankan server API di port `8000`:

**Jika `php` sudah ada di PATH:**
```powershell
cd backend
php artisan serve --host=127.0.0.1 --port=8000
```

**Jika memakai PHP Laragon di PowerShell (tanpa PATH global):**
```powershell
cd "D:\Project Akhir APP Mobile\CrewSync-App\backend"
& {& "D:\laragon\bin\php\php-8.3.33-Win32-vs16-x64\php.exe" "artisan" "serve" "--host=127.0.0.1" "--port=8000"}
```

*(Atau jalankan `.\run-backend.ps1` di dalam folder `backend/`).*

> Jika ingin diakses dari **HP fisik**, jalankan server dengan `--host=0.0.0.0` agar bisa diakses lewat IP LAN komputer.

### 3. Jalankan Frontend Flutter Terhubung ke Database

Buka terminal/PowerShell baru, lalu jalankan dengan `--dart-define` agar frontend memanggil REST API Laravel (bukan mock):

**Untuk Flutter Web (Chrome):**
```powershell
cd frontend
flutter pub get
flutter run -d chrome --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

**Untuk Android Emulator:**
```powershell
cd frontend
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

**Untuk HP Android Fisik (satu jaringan Wi-Fi):**
*(Pastikan backend dijalankan dengan `--host=0.0.0.0`, lalu ganti `192.168.1.10` dengan IP LAN komputer Anda)*
```powershell
cd frontend
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

---

## Menjalankan Frontend Mode Demo (Mock API)

Jika ingin mencoba tampilan tanpa menyalakan backend & database, cukup jalankan `flutter run` biasa (default `AppConfig.useMockApi = true`):

```powershell
cd frontend
flutter pub get
flutter run -d chrome      # tercepat, memakai mock API in-memory
```

> **Catatan:** Menjalankan `flutter run` biasa **tidak** terhubung ke database Laravel/MySQL karena data diambil dari mock in-memory.

---

### Akun Demo

Semua akun memakai password: **`password123`**

| Peran | Email |
|-------|-------|
| Owner | `owner@crewsync.id` |
| HR | `hr@crewsync.id` |
| Supervisor | `supervisor@crewsync.id` |
| Employee | `employee@crewsync.id` |

Akun tambahan: `agus@crewsync.id` (supervisor), `andi@crewsync.id`, `maya@crewsync.id`, `fajar@crewsync.id`, `putri@crewsync.id` (employee), dan `hendra@crewsync.id` (nonaktif).

### Build

```powershell
cd frontend

# APK debug → build/app/outputs/flutter-apk/app-debug.apk
flutter build apk --debug --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1

# Web → build/web
flutter build web --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

## Dokumentasi Backend & Verifikasi Kualitas

- Dokumentasi lengkap seluruh endpoint REST API tersedia di `backend/docs/API.md` dan panduan operasional backend di `backend/README.md`.

```powershell
cd frontend
flutter analyze     # 0 error, hanya info-level lint
flutter test        # 7 test
```

## Author

Davit Saputra — davithengkysaputra2@gmail.com
