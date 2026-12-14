# CrewSync Backend

REST API Laravel untuk aplikasi mobile/Web **CrewSync**. Backend ini melayani
kontrak JSON yang sama dengan mock API frontend, memakai database MySQL
`crewsync_db` yang sudah disiapkan pada folder `database/`.

- PHP 8.3, Laravel 13, Sanctum (Bearer token)
- Base path: `/api/v1`
- Dokumentasi endpoint lengkap: [`docs/API.md`](docs/API.md)
- Frontend: `../frontend` (Flutter)

## Yang perlu disiapkan

1. PHP 8.3+ dan Composer.
2. MySQL aktif.
3. Database `crewsync_db` sudah diimpor dari folder `database/`:

   ```powershell
   mysql -uroot -e "CREATE DATABASE crewsync_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
   mysql -uroot crewsync_db < ..\database\01_schema.sql
   mysql -uroot crewsync_db < ..\database\02_seed.sql
   mysql -uroot crewsync_db < ..\database\03_views.sql
   mysql -uroot crewsync_db < ..\database\04_verify.sql
   ```

4. Salin `.env.example` menjadi `.env`, lalu isi koneksi database:

   ```dotenv
   DB_DATABASE=crewsync_db
   DB_USERNAME=root
   DB_PASSWORD=
   ```

5. Install dependensi dan siapkan aplikasi:

   ```powershell
   composer install
   php artisan key:generate
   php artisan storage:link
   ```

> **PENTING:** jangan menjalankan `php artisan migrate`, `migrate:fresh`, atau
> `db:seed`. Skema dan data demo berasal dari folder `database/`; migration dan
> seeder bawaan Laravel sudah dihapus agar tidak menimpa data.

## Menjalankan

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Cek kesehatan: `GET http://127.0.0.1:8000/up`

Akun demo (password `password123`):

- `owner@crewsync.id`
- `hr@crewsync.id`
- `supervisor@crewsync.id`
- `employee@crewsync.id`

## Menghubungkan Flutter

Jalankan frontend dengan mock dimatikan:

```powershell
cd ..\frontend
flutter run -d chrome `
  --dart-define=USE_MOCK_API=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

- Android emulator: `http://10.0.2.2:8000/api/v1`.
- HP fisik: pakai IP LAN komputer dan jalankan server dengan
  `--host=0.0.0.0`.
- Flutter Web memerlukan CORS; konfigurasi pengembangan ada di
  `config/cors.php` (izinkan `api/*`).

## Struktur penting

```
app/
  Http/Controllers/Api/V1/   controller per modul
  Http/Middleware/           EnsureRole, EnsurePermission
  Models/                    22 model Eloquent
  Services/                  Attendance, Schedule, Geofence, Notifier,
                             AuditLogger, AttendanceBoard
  Support/                   ApiResponse, Presenter, UserScope, Listing
bootstrap/app.php            routing API, alias middleware, renderer error
config/cors.php              CORS Flutter Web
routes/api.php               seluruh route /api/v1
docs/API.md                  dokumentasi kontrak API
```

## Catatan operasional

- Upload disimpan di `storage/app/public`; `php artisan storage:link` wajib
  dijalankan sekali.
- Token Sanctum disimpan di tabel `personal_access_tokens`.
- Log ada di `storage/logs/laravel.log`.
- Timezone `Asia/Jakarta`, locale `id` (format tanggal Indonesia).
- Permission `leave.approve` menentukan apakah supervisor boleh menyetujui
  cuti/koreksi; scope supervisor hanya bawahan langsung.
