<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Department;
use App\Models\Position;
use App\Models\User;
use App\Models\WorkLocation;
use App\Services\AuditLogger;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class EmployeeController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $ids = UserScope::employeeIds($actor);

        $query = User::with(['department', 'position', 'workLocation', 'supervisor'])
            ->whereIn('id', $ids);

        if ($search = trim((string) $request->query('search', ''))) {
            $query->where(function ($q) use ($search) {
                $like = '%'.$search.'%';
                $q->where('name', 'like', $like)
                    ->orWhere('employee_code', 'like', $like)
                    ->orWhere('email', 'like', $like);
            });
        }

        if ($departmentId = $request->query('department_id')) {
            $query->where('department_id', (int) $departmentId);
        }

        if ($positionId = $request->query('position_id')) {
            $query->where('position_id', (int) $positionId);
        }

        $status = (string) $request->query('status', '');
        if ($status === 'active' || $request->query('active') === '1') {
            $query->where('is_active', true);
        } elseif ($status === 'inactive') {
            $query->where('is_active', false);
        }

        $items = $query->orderBy('name')->get();

        [$rows, $meta] = Listing::paginate($items, $request, fn (User $user) => Presenter::user($user));

        return ApiResponse::success($rows, meta: $meta);
    }

    public function show(Request $request, User $employee): JsonResponse
    {
        if (! UserScope::has($request->user(), $employee->id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $employee->load(['department', 'position', 'workLocation', 'supervisor']);

        return ApiResponse::success(Presenter::user($employee));
    }

    public function store(Request $request): JsonResponse
    {
        $actor = $request->user();
        $data = $this->validatePayload($request, $actor);

        $employee = User::create([
            ...$this->payload($data),
            'password' => 'password123',
            'is_active' => true,
        ]);

        $this->syncPermissions($employee, $employee->role);

        $employee->load(['department', 'position', 'workLocation', 'supervisor']);

        AuditLogger::log($actor, 'employee.create', 'employee', $employee->id);

        return ApiResponse::success(Presenter::user($employee), 'Karyawan berhasil ditambahkan', status: 201);
    }

    public function update(Request $request, User $employee): JsonResponse
    {
        $actor = $request->user();

        if ($actor->role === 'hr' && in_array($employee->role, ['owner', 'hr'], true)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $data = $this->validatePayload($request, $actor, $employee);

        // Role akun sendiri tidak boleh diubah agar tidak kehilangan akses.
        if ($employee->id === $actor->id) {
            $data['role'] = $employee->role;
        }

        $employee->update($this->payload($data));

        $employee->load(['department', 'position', 'workLocation', 'supervisor']);

        AuditLogger::log($actor, 'employee.update', 'employee', $employee->id);

        return ApiResponse::success(Presenter::user($employee), 'Data karyawan berhasil diperbarui');
    }

    public function deactivate(Request $request, User $employee): JsonResponse
    {
        $actor = $request->user();

        if ($employee->id === $actor->id) {
            return ApiResponse::error('Anda tidak dapat menonaktifkan akun sendiri.', 422);
        }

        if ($actor->role === 'hr' && in_array($employee->role, ['owner', 'hr'], true)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $employee->update(['is_active' => false]);

        $employee->load(['department', 'position', 'workLocation', 'supervisor']);

        AuditLogger::log($actor, 'employee.deactivate', 'employee', $employee->id);

        return ApiResponse::success(Presenter::user($employee), 'Karyawan dinonaktifkan');
    }

    /**
     * @return array<string, mixed>
     */
    private function validatePayload(Request $request, User $actor, ?User $existing = null): array
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => [
                'required', 'email', 'max:150',
                Rule::unique('users', 'email')->ignore($existing?->id),
            ],
            'phone' => ['nullable', 'string', 'max:30'],
            'employee_code' => [
                'required', 'string', 'max:30',
                Rule::unique('users', 'employee_code')->ignore($existing?->id),
            ],
            'department_id' => ['required', 'integer', 'exists:departments,id'],
            'position_id' => ['required', 'integer', 'exists:positions,id'],
            'work_location_id' => ['required', 'integer', 'exists:work_locations,id'],
            'supervisor_id' => ['nullable', 'integer', 'exists:users,id'],
            'join_date' => ['required', 'date_format:Y-m-d'],
            'role' => ['required', 'in:owner,hr,supervisor,employee'],
            'is_active' => ['nullable', 'boolean'],
        ], [
            'name.required' => 'Nama lengkap wajib diisi.',
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'email.unique' => 'Email sudah digunakan.',
            'employee_code.required' => 'Employee code wajib diisi.',
            'employee_code.unique' => 'Employee code sudah digunakan.',
            'department_id.required' => 'Departemen wajib dipilih.',
            'position_id.required' => 'Jabatan wajib dipilih.',
            'work_location_id.required' => 'Lokasi kerja wajib dipilih.',
            'join_date.required' => 'Tanggal bergabung wajib diisi.',
            'join_date.date_format' => 'Format tanggal bergabung tidak valid.',
        ]);

        if (! Department::whereKey($data['department_id'])->exists()) {
            throw ValidationException::withMessages(['department_id' => ['Departemen wajib dipilih.']]);
        }

        if (! Position::whereKey($data['position_id'])->exists()) {
            throw ValidationException::withMessages(['position_id' => ['Jabatan wajib dipilih.']]);
        }

        if (! WorkLocation::whereKey($data['work_location_id'])->exists()) {
            throw ValidationException::withMessages(['work_location_id' => ['Lokasi kerja wajib dipilih.']]);
        }

        $allowed = $actor->role === 'owner'
            ? ['owner', 'hr', 'supervisor', 'employee']
            : ['supervisor', 'employee'];

        if (! in_array($data['role'], $allowed, true)) {
            throw ValidationException::withMessages([
                'role' => ['Anda tidak dapat menetapkan role ini.'],
            ]);
        }

        return $data;
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    private function payload(array $data): array
    {
        return [
            'name' => trim($data['name']),
            'email' => strtolower(trim($data['email'])),
            'phone' => filled($data['phone'] ?? null) ? trim($data['phone']) : null,
            'employee_code' => trim($data['employee_code']),
            'department_id' => (int) $data['department_id'],
            'position_id' => (int) $data['position_id'],
            'work_location_id' => (int) $data['work_location_id'],
            'supervisor_id' => filled($data['supervisor_id'] ?? null) ? (int) $data['supervisor_id'] : null,
            'join_date' => $data['join_date'],
            'role' => $data['role'],
            'is_active' => array_key_exists('is_active', $data) ? (bool) $data['is_active'] : true,
        ];
    }

    private function syncPermissions(User $employee, string $role): void
    {
        $permissions = $role === 'employee' ? [] : [\App\Models\Permission::where('name', 'leave.approve')->value('id')];

        $employee->permissions()->sync(array_filter($permissions));
    }
}
