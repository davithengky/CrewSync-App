# CrewSync-App

Monorepo **CrewSync** — aplikasi mobile manajemen tenaga kerja (workforce management) untuk mengelola karyawan, jadwal shift, absensi berbasis lokasi, tugas lapangan, cuti, dan penilaian kinerja.

Frontend dibangun dengan Flutter (Android, iOS, Web, Desktop) dan berjalan penuh menggunakan mock API bawaan, sehingga aplikasi bisa dicoba tanpa backend. Backend Laravel menyusul.

## Struktur Repo

```
CrewSync-App/
├── frontend/      → Aplikasi Flutter (MVP, siap demo)
└── backend/       → REST API Laravel (menyusul)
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

## Menjalankan Frontend

Prasyarat: Flutter SDK 3.9+ dan Chrome (untuk mode web).

```bash
cd frontend
flutter pub get
flutter run -d chrome      # tercepat, memakai mock API
```

Atau jalankan di perangkat/emulator Android:

```bash
flutter devices
flutter run
```

### Akun Demo

Semua akun memakai password `password123`.

| Peran | Email |
|-------|-------|
| Owner | `owner@crewsync.id` |
| HR | `hr@crewsync.id` |
| Supervisor | `supervisor@crewsync.id` |
| Employee | `employee@crewsync.id` |

Default aplikasi memakai mock API (`AppConfig.useMockApi = true`), jadi tidak perlu backend untuk mencoba semua fitur.

### Build

```bash
# APK debug → build/app/outputs/flutter-apk/app-debug.apk
flutter build apk --debug

# Web → build/web
flutter build web
```

## Backend

Folder `backend/` masih placeholder. Rencana: Laravel REST API dengan base URL `/api/v1`, envelope respons `{ success, message, data, meta }`, dan status code `200, 201, 401, 403, 404, 409, 422`.

Saat backend siap, frontend diarahkan ke server:

```bash
cd frontend
flutter run \
  --dart-define=USE_MOCK_API=false \
  --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

## Verifikasi Kualitas

```bash
cd frontend
flutter analyze     # 0 error, hanya info-level lint
flutter test        # 7 test
```

## Author

Davit Saputra — davithengkysaputra2@gmail.com
