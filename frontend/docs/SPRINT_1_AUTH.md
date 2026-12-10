# Sprint 1 — Authentication Module

Dokumen ini mencatat kontrak backend, arsitektur, dan hal yang belum tersedia
setelah modul authentication dibangun.

## Arsitektur

```text
lib/features/auth/
  data/
    datasources/
      auth_remote_data_source.dart   # HTTP mentah (AuthRemoteDataSourceImpl)
      demo_accounts.dart             # akun development (bukan data produksi)
    models/
      app_user.dart                  # AuthModel: user + role + employee profile
      auth_session.dart              # token + user opsional
      employee_profile.dart
    repositories/
      auth_repository.dart           # kontrak
      auth_repository_impl.dart      # produksi (remote data source)
      auth_fixture_repository.dart   # development fixtures
  domain/
    auth_state.dart                  # booting / unauthenticated / authenticated + isSubmitting + error
    forgot_password_state.dart
  presentation/
    pages/  splash_page.dart, login_page.dart, forgot_password_page.dart
    providers/ auth_providers.dart, forgot_password_provider.dart
    widgets/ demo_accounts_card.dart
```

Provider utama:

- `authRemoteDataSourceProvider` → `AuthRemoteDataSourceImpl`
- `authRepositoryProvider` → `AuthRepositoryImpl` (atau fixture di mode dev)
- `authControllerProvider` → `AuthController` (`Notifier<AuthState>`)
- `currentUserProvider` → `AppUser?`

Status pada `AuthState`:

| Dimensi | Field | Arti |
| --- | --- | --- |
| Loading | `isSubmitting` | Request login/logout/profil sedang berjalan |
| Authenticated | `status == authenticated` | Token valid dan profil tersedia |
| Unauthenticated | `status == unauthenticated` | Belum login / sesi berakhir |
| Authentication error | `errorMessage`, `fieldErrors` | Pesan gagal login + error per field |

Error tidak dijadikan status terpisah agar kombinasi `isSubmitting` + error +
status tetap eksplisit dan router tidak perlu menangani status tambahan.

## Alur

### Splash

1. Baca token dari secure storage.
2. Tanpa token → `unauthenticated` → router ke `/login`.
3. Dengan token → `GET /auth/me`.
4. Valid → user disimpan di state → router ke dashboard sesuai role.
5. Tidak valid (401/403) → token dihapus → `/login`.
6. Error jaringan → sesi lokal tidak dipercaya; token hanya dihapus pada error
   non-jaringan. Pesan jaringan ditampilkan di halaman login.

### Login

- `POST /auth/login` → simpan token → `GET /auth/me` bila respons login tidak
  menyertakan profil (backend boleh mengirim `user` atau hanya `token`).
- Double submission dicegah lewat `isSubmitting`.
- Gagal → token yang sempat disimpan dihapus, pesan + `errors` Laravel
  dipetakan ke field terkait.

### Logout

- Dialog konfirmasi → `POST /auth/logout`.
- Sukses atau gagal (server mati) → token lokal dihapus dan state dibersihkan.
- Router otomatis kembali ke `/login`.

### HTTP 401

- `ApiInterceptor` tidak menambahkan header bila token kosong.
- 401 dari endpoint terlindungi memicu `SessionEvents.notifyExpired()`.
- `AuthController` menghapus token dan mengosongkan user.
- 401 dari `/auth/login` tidak memicu event (itu kegagalan kredensial).
- Tidak ada refresh token. Backend belum menyediakan mekanismenya.

### Role-based redirect

| Role | Dashboard |
| --- | --- |
| `owner` | `/app/dashboard/owner` |
| `hr` | `/app/dashboard/hr` |
| `supervisor` | `/app/dashboard/supervisor` |
| `employee` | `/app/dashboard/employee` |

Dashboard masih placeholder Sprint 2. Guard role juga menolak akses ke route
modul yang bukan hak role tersebut.

## Kontrak endpoint yang dipakai

Base URL terpusat di `lib/app/config/env.dart`.

### `POST /auth/login`

```json
{ "email": "user@company.com", "password": "secret" }
```

Respons yang didukung:

```json
{
  "success": true,
  "message": "Login berhasil.",
  "data": {
    "token": "1|sanctum-token",
    "user": {
      "id": 4,
      "name": "Rina Wulandari",
      "email": "rina@company.com",
      "phone": "0812...",
      "role": "employee",
      "is_active": true,
      "employee": {
        "id": 4,
        "employee_code": "EMP-0004",
        "department": { "name": "Operations" },
        "position": { "name": "Store Associate" },
        "work_location": { "name": "Cabang Dago" },
        "supervisor": { "name": "Andi Pratama" },
        "join_date": "2024-01-15",
        "employment_status": "active"
      }
    }
  }
}
```

Respons minimal `{ "data": { "token": "..." } }` juga diterima; aplikasi akan
memanggil `/auth/me` untuk mengambil profil.

Error validasi yang diharapkan:

```json
{
  "success": false,
  "message": "Data yang dikirim tidak valid.",
  "errors": { "email": ["Email atau password salah."] }
}
```

### `GET /auth/me`

Mengembalikan `data` berisi objek user (boleh dibungkus `user`). Wajib memuat
`id`, `name`, `email`, `role`, dan `employee` bila ada.

### `POST /auth/logout`

Tanpa body. Respons apa pun dianggap selesai; sesi lokal tetap dibersihkan.

### `POST /auth/forgot-password`

```json
{ "email": "user@company.com" }
```

**Belum tersedia di backend.** Frontend sudah menyiapkan repository method dan
halaman. Saat endpoint belum ada / gagal, UI menampilkan pesan error dan
**tidak** menampilkan klaim berhasil. Pada mode fixtures, endpoint ini
mengembalikan `501 ENDPOINT_UNAVAILABLE` dengan pesan yang jelas.

### `POST /auth/reset-password` (belum dipakai UI)

Sudah terdaftar di `ApiEndpoints.resetPassword` untuk sprint berikutnya, namun
halaman reset password belum termasuk Sprint 1 (membutuhkan deep link token
dari email).

### `PUT /profile` dan `PUT /profile/password`

Sudah tersedia di repository/controller untuk kebutuhan profil. Halaman
pengaturan profil belum dibangun pada sprint ini.

## Endpoint yang belum tersedia

| Endpoint | Status | Dampak |
| --- | --- | --- |
| `POST /auth/forgot-password` | Belum ada | Halaman lupa password menampilkan error jujur, bukan sukses palsu |
| `POST /auth/reset-password` | Belum ada | Halaman reset password belum dibuat |
| Seluruh endpoint modul (employees, attendance, dll.) | Belum ada | Masih placeholder |

## Testing

```bash
flutter test
```

Cakupan authentication:

- Login berhasil, login gagal, email/password kosong.
- Token tidak tersedia, token valid, token tidak valid.
- Logout (server sukses dan server gagal).
- Redirect tiap role ke dashboard masing-masing.
- HTTP 401 (event sesi berakhir, header token, pengecualian login).
- Parsing profil `/auth/me` termasuk employee profile.

## Catatan

- Data fixture hanya aktif dengan `--dart-define=USE_DEV_FIXTURES=true` pada
  build debug dan environment `development`.
- Token tidak pernah dicetak ke log; `LogInterceptor` hanya aktif di debug dan
  tidak menampilkan header/body.
