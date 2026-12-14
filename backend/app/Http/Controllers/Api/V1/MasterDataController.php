<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Department;
use App\Models\Position;
use App\Models\Schedule;
use App\Models\Shift;
use App\Models\User;
use App\Models\WorkLocation;
use App\Services\AuditLogger;
use App\Support\ApiResponse;
use App\Support\Listing;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class MasterDataController extends Controller
{
    /**
     * @var array<string, class-string<Model>>
     */
    private const MODELS = [
        'departments' => Department::class,
        'positions' => Position::class,
        'work-locations' => WorkLocation::class,
        'shifts' => Shift::class,
    ];

    public function index(Request $request, string $kind): JsonResponse
    {
        $model = $this->model($kind);
        $query = $model::query();

        if ($request->query('active') === '1') {
            $query->where('is_active', true);
        }

        if ($search = trim((string) $request->query('search', ''))) {
            $query->where('name', 'like', '%'.$search.'%');
        }

        $items = $query->orderBy('name')->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (Model $item) => $this->present($kind, $item),
            defaultPerPage: 100,
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    public function store(Request $request, string $kind): JsonResponse
    {
        $data = $this->validatePayload($request, $kind);
        $model = $this->model($kind);

        $item = $model::create($data);
        $item->refresh();

        AuditLogger::log($request->user(), $kind.'.create', $kind, $item->id);

        return ApiResponse::success(
            $this->present($kind, $item),
            'Data berhasil ditambahkan',
            status: 201,
        );
    }

    /**
     * Catatan: Laravel mengirim parameter rute sesuai urutan URI ({id}) lebih
     * dulu, baru nilai default ('kind'), sehingga urutan argumen harus $id, $kind.
     */
    public function update(Request $request, string $id, string $kind): JsonResponse
    {
        $model = $this->model($kind);
        $item = $model::find((int) $id);

        if ($item === null) {
            return ApiResponse::error('Data tidak ditemukan.', 404);
        }

        $data = $this->validatePayload($request, $kind, $item->id);
        $item->update($data);

        AuditLogger::log($request->user(), $kind.'.update', $kind, $item->id);

        return ApiResponse::success(
            $this->present($kind, $item->fresh()),
            'Data berhasil diperbarui',
        );
    }

    public function destroy(Request $request, string $id, string $kind): JsonResponse
    {
        $model = $this->model($kind);
        $item = $model::find((int) $id);

        if ($item === null) {
            return ApiResponse::error('Data tidak ditemukan.', 404);
        }

        $conflict = $this->deletionConflict($kind, $item);

        if ($conflict !== null) {
            return ApiResponse::error($conflict, 409);
        }

        $item->delete();

        AuditLogger::log($request->user(), $kind.'.delete', $kind, $id);

        return ApiResponse::success(null, 'Data berhasil dihapus');
    }

    /**
     * @return class-string<Model>
     */
    private function model(string $kind): string
    {
        abort_unless(isset(self::MODELS[$kind]), 404);

        return self::MODELS[$kind];
    }

    /**
     * Nama tabel fisik (dash pada URL tidak sama dengan underscore di SQL).
     */
    private function table(string $kind): string
    {
        return $kind === 'work-locations' ? 'work_locations' : $kind;
    }

    /**
     * @return array<string, mixed>
     */
    private function validatePayload(Request $request, string $kind, ?int $ignoreId = null): array
    {
        $nameRule = [
            'required', 'string', 'max:120',
            Rule::unique($this->table($kind), 'name')->ignore($ignoreId),
        ];

        $rules = ['name' => $nameRule, 'is_active' => ['nullable', 'boolean']];
        $messages = [
            'name.required' => 'Nama wajib diisi.',
            'name.unique' => 'Nama sudah digunakan.',
        ];

        if ($kind === 'departments' || $kind === 'positions') {
            $rules['description'] = ['nullable', 'string', 'max:255'];
        }

        if ($kind === 'work-locations') {
            $rules += [
                'address' => ['required', 'string', 'max:255'],
                'latitude' => ['required', 'numeric', 'between:-90,90'],
                'longitude' => ['required', 'numeric', 'between:-180,180'],
                'attendance_radius_m' => ['required', 'integer', 'min:1'],
            ];
            $messages += [
                'address.required' => 'Alamat wajib diisi.',
                'latitude.between' => 'Latitude tidak valid (-90 s/d 90).',
                'longitude.between' => 'Longitude tidak valid (-180 s/d 180).',
                'attendance_radius_m.min' => 'Radius harus bernilai positif.',
            ];
        }

        if ($kind === 'shifts') {
            $rules += [
                'start_time' => ['required', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
                'end_time' => ['required', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
                'break_duration_minutes' => ['required', 'integer', 'min:0'],
                'grace_period_minutes' => ['required', 'integer', 'min:0'],
            ];
            $messages += [
                'start_time.regex' => 'Jam mulai tidak valid.',
                'end_time.regex' => 'Jam selesai tidak valid.',
                'break_duration_minutes.min' => 'Durasi istirahat tidak boleh negatif.',
                'grace_period_minutes.min' => 'Grace period tidak boleh negatif.',
            ];
        }

        $data = $request->validate($rules, $messages);

        if ($kind === 'departments' || $kind === 'positions') {
            $data['description'] = filled($data['description'] ?? null) ? trim($data['description']) : null;
        }

        if ($kind === 'work-locations') {
            $data['address'] = trim($data['address']);
            $data['latitude'] = (float) $data['latitude'];
            $data['longitude'] = (float) $data['longitude'];
            $data['attendance_radius_m'] = (int) $data['attendance_radius_m'];
        }

        if ($kind === 'shifts') {
            $data['start_time'] = substr($data['start_time'], 0, 5);
            $data['end_time'] = substr($data['end_time'], 0, 5);
            $data['break_duration_minutes'] = (int) $data['break_duration_minutes'];
            $data['grace_period_minutes'] = (int) $data['grace_period_minutes'];
        }

        if (array_key_exists('is_active', $data)) {
            $data['is_active'] = (bool) $data['is_active'];
        }

        $data['name'] = trim($data['name']);

        return $data;
    }

    private function deletionConflict(string $kind, Model $item): ?string
    {
        if ($kind === 'departments' && User::where('department_id', $item->id)->exists()) {
            return 'Departemen masih memiliki karyawan. Pindahkan karyawan terlebih dahulu.';
        }

        if ($kind === 'positions' && User::where('position_id', $item->id)->exists()) {
            return 'Jabatan masih dipakai karyawan. Pindahkan karyawan terlebih dahulu.';
        }

        if ($kind === 'work-locations' && Schedule::where('work_location_id', $item->id)->exists()) {
            return 'Lokasi kerja sudah dipakai jadwal. Nonaktifkan saja agar histori tetap tersimpan.';
        }

        if ($kind === 'shifts' && Schedule::where('shift_id', $item->id)->exists()) {
            return 'Shift sudah dipakai jadwal. Nonaktifkan saja agar histori tetap tersimpan.';
        }

        return null;
    }

    /**
     * @return array<string, mixed>
     */
    private function present(string $kind, Model $item): array
    {
        $data = $item->toArray();
        unset($data['created_at'], $data['updated_at']);

        if ($kind === 'departments') {
            $data['employees_count'] = User::where('department_id', $item->id)->count();
        }

        if ($kind === 'positions') {
            $data['employees_count'] = User::where('position_id', $item->id)->count();
        }

        if ($kind === 'work-locations') {
            $data['employees_count'] = User::where('work_location_id', $item->id)->count();
        }

        if ($kind === 'shifts') {
            $data['start_time'] = substr((string) $item->start_time, 0, 5);
            $data['end_time'] = substr((string) $item->end_time, 0, 5);
        }

        return $data;
    }
}
