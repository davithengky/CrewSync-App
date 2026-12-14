# CrewSync Backend

API Laravel untuk aplikasi CrewSync (Workforce Management).

Status: **Menyusul** — folder ini disiapkan sebagai tempat backend.

## Kontrak API

Mengikuti mocks di `../frontend/lib/core/network/mock/`:

- Base URL: `/api/v1`
- Envelope: `{ success, message, data, meta }`
- Status codes: 200, 201, 401, 403, 404, 409, 422

Referensi endpoint lengkap: `../docs/CrewSync_System_Design.md`

## Menjalankan (nanti)

```bash
composer install
php artisan migrate --seed
php artisan serve   # http://127.0.0.1:8000
```

Frontend diarahkan ke backend:

```bash
cd ../frontend
flutter run --dart-define=USE_MOCK_API=false --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```