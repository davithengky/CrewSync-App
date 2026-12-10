# CrewSync

**Workforce Management App** — aplikasi mobile untuk mengelola karyawan, absensi, jadwal kerja, tugas, cuti, dan performa dalam satu tempat.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod-40C4FF)](https://riverpod.dev)
[![GoRouter](https://img.shields.io/badge/Routing-GoRouter-6C63FF)](https://pub.dev/packages/go_router)
[![Status](https://img.shields.io/badge/Status-Sprint%201%20%E2%80%94%20Authentication-success)]()

---

## Tentang

CrewSync dirancang untuk empat peran pengguna:

| Role | Kebutuhan utama |
| --- | --- |
| **Owner** | Melihat ringkasan operasional dan performa perusahaan |
| **HR / Admin** | Mengelola data karyawan, departemen, jabatan, dan lokasi kerja |
| **Supervisor** | Mengatur jadwal, tugas, dan memantau kehadiran tim |
| **Employee** | Absensi, melihat jadwal, mengerjakan tugas, dan mengajukan cuti |

Aplikasi dibangun dengan arsitektur **feature-first** (`data` / `domain` / `presentation`) agar setiap modul bisa dikembangkan dan diuji secara terpisah.

---

## Status

**Sprint 1 — Authentication** selesai dan stabil.

- Splash screen dengan validasi session ke server
- Login dengan validasi form dan penanganan error
- Lupa password (UI siap, endpoint backend belum tersedia)
- Session management dengan secure storage
- Redirect otomatis sesuai role
- Logout dengan konfirmasi
- Penanganan `401` yang membersihkan session lokal
- Development fixtures untuk demo tanpa backend

Modul fitur lain (dashboard, karyawan, absensi, jadwal, tugas, cuti, performa, laporan) masih berupa placeholder dan akan dikerjakan pada sprint berikutnya.

---

## Teknologi

| Bagian | Teknologi |
| --- | --- |
| Mobile app | Flutter, Material 3, font Inter |
| State management | Riverpod |
| Routing | GoRouter |
| HTTP client | Dio |
| Penyimpanan token | flutter_secure_storage |
| Chart & peta | fl_chart, geolocator |
| Backend *(rencana)* | Laravel 12, Sanctum, MySQL |

---

## Struktur Repository

```text
CrewSync-App/
├── frontend/     # Aplikasi Flutter (aktif)
└── backend/      # REST API Laravel (belum tersedia)
```

Detail struktur dan panduan di dalam `frontend/` ada di [`frontend/README.md`](frontend/README.md).

---

## Menjalankan Aplikasi

### Prasyarat

- Flutter SDK dengan Dart `>= 3.13.2`
- Android Studio / emulator Android (atau perangkat fisik)
- Git

### Mode demo (tanpa backend)

```bash
cd frontend
flutter pub get
flutter run --dart-define=USE_DEV_FIXTURES=true
```

Akun demo (password semua: `password`):

| Role | Email |
| --- | --- |
| Owner | `owner@crewsync.test` |
| HR / Admin | `hr@crewsync.test` |
| Supervisor | `supervisor@crewsync.test` |
| Employee | `employee@crewsync.test` |

> Data dummy hanya aktif pada build debug dengan environment `development`. Flag ini tidak pernah aktif di build release.

### Mode backend asli

```bash
cd frontend
flutter run --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

- `APP_ENV`: `development` (default) atau `production`
- `API_BASE_URL`: override base URL API (default emulator: `http://10.0.2.2:8000/api/v1`)
- Build production mewajibkan HTTPS

---

## Verifikasi

```bash
cd frontend
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

---

## Dokumentasi

| Dokumen | Isi |
| --- | --- |
| [`frontend/README.md`](frontend/README.md) | Panduan teknis aplikasi Flutter |
| [`frontend/docs/SPRINT_1_AUTH.md`](frontend/docs/SPRINT_1_AUTH.md) | Kontrak endpoint dan detail Sprint 1 |
| [`frontend/CrewSync_PRD.md`](frontend/CrewSync_PRD.md) | Product Requirements Document |
| [`frontend/CrewSync_System_Design.md`](frontend/CrewSync_System_Design.md) | Desain arsitektur sistem |
| [`frontend/CrewSync_UI_UX_Specification.md`](frontend/CrewSync_UI_UX_Specification.md) | Spesifikasi UI/UX dan design system |

---

## Roadmap

- [x] **Sprint 1** — Authentication: splash, login, lupa password, session, role redirect, logout
- [ ] **Sprint 2** — Dashboard per role dan modul master data
- [ ] **Sprint 3** — Absensi, jadwal, dan tugas
- [ ] **Sprint 4** — Cuti, performa, dan laporan
- [ ] **Sprint 5** — Notifikasi, polishing, dan persiapan rilis

---

## Catatan

- Backend belum tersedia; aplikasi saat ini berjalan dengan development fixtures.
- Endpoint lupa password belum diimplementasikan di backend, sehingga UI menampilkan error yang jujur (bukan pesan sukses palsu).
- Token disimpan di secure storage dan selalu divalidasi ke server saat aplikasi dibuka.
