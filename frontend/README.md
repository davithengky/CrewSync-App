# CrewSync — Flutter Frontend

Aplikasi mobile Workforce Management System (Flutter) untuk 4 role:
Owner, HR/Admin, Supervisor, dan Employee.

## Status

**Sprint 1 — Authentication** — splash, login, lupa password, session
management, role-based redirect, dan logout sudah tersedia. Detail kontrak
endpoint ada di [`docs/SPRINT_1_AUTH.md`](docs/SPRINT_1_AUTH.md). Halaman fitur
lain (dashboard, karyawan, absensi, jadwal, tugas, cuti, dll.) belum
diimplementasikan dan masih berupa placeholder yang jujur (tanpa data palsu).

## Menjalankan

Backend belum tersedia. Gunakan data dummy development:

```bash
flutter run --dart-define=USE_DEV_FIXTURES=true
```

Akun dummy (password semua: `password`):

| Role | Email |
| --- | --- |
| Owner | `owner@crewsync.test` |
| HR / Admin | `hr@crewsync.test` |
| Supervisor | `supervisor@crewsync.test` |
| Employee | `employee@crewsync.test` |

Data dummy hanya aktif di build debug dengan environment `development`.
Flag ini tidak pernah aktif di build release.

### Backend asli

```bash
flutter run --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

- `APP_ENV`: `development` (default) atau `production`.
- `API_BASE_URL`: override base URL terpusat (lihat `lib/app/config/env.dart`).
- Default development: `http://10.0.2.2:8000/api/v1` (emulator Android).
- Production wajib HTTPS.

## Perintah verifikasi

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

## Struktur

```text
lib/
  main.dart
  app/
    app.dart
    config/       # environment terpusat
    constants/
    router/       # route paths, names, guards, shell, unknown route
    theme/        # AppColors, AppTextStyles, AppSpacing, AppRadius, AppTheme
  core/
    errors/
    network/      # DioClient, ApiEndpoints, ApiInterceptor, ApiException
    storage/      # secure token storage
    utils/
    widgets/      # AppButton, AppTextField, AppCard, AppStatusBadge, ...
  features/
    auth/         # data / domain / presentation (satu-satunya fitur aktif)
    dashboard|profile|employees|departments|positions|work_locations|
    shifts|schedules|attendance|tasks|leave|performance|reports|
    notifications # folder data / domain / presentation (kosong, sprint berikutnya)
  shared/
    models/
    providers/
    widgets/
```
