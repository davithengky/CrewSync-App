# CrewSync — Flutter Frontend

Frontend Flutter untuk CrewSync (Workforce Management) sesuai **PRD**, **System Design**, dan **UI/UX Specification**.
Stack: Flutter 3.x, Riverpod, GoRouter, Dio, flutter_secure_storage, geolocator, image_picker.

## 1. Menjalankan

Kerangka platform (android/ios/web/windows/macos/linux) sudah ada, jadi **tidak perlu** `flutter create` lagi.

```bash
flutter pub get
flutter run -d chrome      # paling cepat, mode DEMO (data contoh in-memory)
# atau (setelah HP/emulator terhubung, lihat id dengan `flutter devices`)
flutter run -d <id-perangkat>
```

Catatan platform:
- **Web/Chrome**: langsung jalan tanpa konfigurasi tambahan.
- **Windows desktop**: butuh Visual Studio dengan workload *Desktop development with C++* (MSVC, CMake, Windows 10 SDK). Tanpa itu, gunakan Chrome atau Android.
- **Android**: permission lokasi & INTERNET sudah ada di `android/app/src/main/AndroidManifest.xml`.
- **iOS/macOS**: deskripsi izin lokasi/kamera/galeri dan entitlement macOS sudah ditambahkan.

### Konfigurasi Android (sudah diterapkan)
`android/app/build.gradle(.kts)` → `minSdk = 23` (untuk secure storage terenkripsi).
`android/app/src/main/AndroidManifest.xml`, di dalam `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
### Konfigurasi iOS
`ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key><string>Lokasi dipakai saat check-in/check-out untuk memastikan Anda berada di lokasi kerja.</string>
<key>NSCameraUsageDescription</key><string>Kamera dipakai untuk mengambil foto bukti tugas.</string>
<key>NSPhotoLibraryUsageDescription</key><string>Galeri dipakai untuk memilih bukti tugas/lampiran.</string>
```

## 2. Mode Demo vs Backend Asli
Default **USE_MOCK_API=true**: semua request Dio dilayani `MockServer` (lib/core/network/mock) yang meniru
kontrak REST API Laravel (`/api/v1`, envelope `{success,message,data,meta}`, kode 401/403/404/409/422) *dan aturan bisnisnya*
(overlap jadwal → 409, geofence Haversine + akurasi GPS, state machine tugas, scope RBAC). Data hilang saat app di-restart.

Pindah ke backend Laravel — tidak ada kode yang perlu diubah:
```bash
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

Akun demo (password `password123`): `owner@crewsync.id`, `hr@crewsync.id`, `supervisor@crewsync.id`, `employee@crewsync.id`
(+ `agus@`, `andi@`, `maya@`, `fajar@`, `putri@crewsync.id`; `hendra@` nonaktif).
Di halaman Attendance (mode demo) ada panel **simulasi GPS** (di lokasi / di luar area / akurasi rendah / GPS asli) agar geofence bisa diuji di emulator.

## 2b. Desain (terbaru)
Gaya **terang profesional**: latar `#F5F6F8`, kartu putih berborder tipis (radius 20–26), angka besar, aksen biru `#2563EB`,
tombol utama navy `#0F172A`, avatar kotak membulat, header halaman tanpa garis, tab segmented-pill, dan
**navigasi bawah melayang** (pill putih, item aktif = pill navy + label; otomatis tersembunyi saat keyboard terbuka).
Semua token ada di `lib/app/theme/` dan komponen bersama di `lib/shared/widgets/`, sehingga warna/bentuk bisa diubah dari satu tempat.
Pola UI profesional yang dipakai di semua layar: grup pengaturan berikon (Profile/More), form per-section dalam kartu
dengan **bar aksi menempel di bawah**, stepper status (tugas & cuti), ringkasan angka (monitoring absensi), kartu header detail.
Dark mode belum ada.

## 3. Struktur
```
lib/
  app/        router (GoRouter + guard role), theme (token UI/UX Spec), config
  core/       network (Dio, interceptor, ApiException, mock/), storage, utils
  shared/     models, providers (paged, lookups), widgets (design system)
  features/   auth, dashboard, employees, organization (master data), schedules,
              attendance, tasks, leave, performance, reports, notifications, profile, audit, shell
```

## 4. Cakupan fitur
| Area | Status |
|---|---|
| Login, lupa password, sesi (token di secure storage), auto-logout 401, guard role | ✅ |
| Dashboard Owner / HR / Supervisor / Employee (data dari API) | ✅ |
| Employees: list+search+filter+pagination, detail, tambah/ubah, nonaktifkan | ✅ |
| Departments, Positions, Work Locations, Shifts (CRUD + aktif/nonaktif) | ✅ |
| Schedules: Week/Month, filter, buat/ubah/publish/batal/hapus draft, riwayat, shift lintas tengah malam, konflik 409 | ✅ |
| Attendance: check-in/out + GPS + izin lokasi + semua kegagalan dijelaskan, riwayat, monitoring | ✅ |
| Tasks: filter, buat, mulai, upload bukti (validasi tipe/ukuran), submit, approve/revisi, komentar | ✅ |
| Leave: ajukan (+lampiran), approve/reject (+catatan), batalkan, filter | ✅ |
| Performance: lihat evaluasi, form review (kriteria & bobot dari server) | ✅ |
| Reports: Attendance/Schedule/Task/Leave/Performance + filter, ringkasan, grafik, tabel berpaginasi | ✅ |
| Notifications (badge, baca, baca semua, deep link), Profile (edit, ganti password, logout), Audit Logs | ✅ |

## 5. Asumsi & hal yang perlu dikonfirmasi dengan backend
Endpoint di luar daftar System Design (dipakai karena kebutuhan PRD/UI Spec — sesuaikan jika backend berbeda):
`PUT /positions|/work-locations|/shifts|/departments/{id}` (edit + `is_active`), `POST /employees/{id}/deactivate`,
`DELETE /schedules/{id}` (draft), `POST /tasks` menerima `employee_ids[]`, `GET /my/tasks`, `GET /my/schedules?date=`,
`GET /leave-requests?mine=1`, `GET /leave-types`, `GET /reports/leave`, `GET /performance/criteria`,
`GET|POST /performance/reviews`, `GET /audit-logs`, `GET /notifications` (meta `unread_count`), `PUT /profile`, `PUT /profile/password`.

- **Bobot/rumus kinerja** tidak di-hardcode: kriteria + bobot dikirim server; skor total dihitung server (angka di MockServer hanya contoh).
- Waktu absensi **tidak** dikirim client; server memakai waktunya sendiri. Aturan "check-in dibuka 60 menit sebelum shift" & akurasi GPS ≤ 50 m ada di backend (UI hanya memberi petunjuk).
- Bottom navigation dibatasi 5 item: Owner/HR/Supervisor memakai tab **More** untuk Reports, Profile, dll.

## 6. Belum dibuat (di luar P0 yang diminta/ada di spesifikasi, perlu endpoint)
User Management & Company Settings (Owner), koreksi absensi oleh HR, ekspor laporan (CSV/PDF), push notification (FCM), mode offline.
