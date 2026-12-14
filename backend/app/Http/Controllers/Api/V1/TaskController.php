<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Task;
use App\Models\TaskAssignment;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\Notifier;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

class TaskController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return $this->list($request, mine: false);
    }

    public function mine(Request $request): JsonResponse
    {
        return $this->list($request, mine: true);
    }

    public function show(Request $request, Task $task): JsonResponse
    {
        $actor = $request->user();
        $task = $this->load($task);
        $visible = $this->visibleAssignments($task, $actor);

        if ($actor->role === 'employee' && ! $visible->contains('employee_id', $actor->id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($actor->role === 'supervisor' && $visible->isEmpty() && $task->created_by !== $actor->id) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        return ApiResponse::success($this->present($task, $actor));
    }

    public function store(Request $request): JsonResponse
    {
        $actor = $request->user();

        $data = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'priority' => ['required', 'in:low,medium,high,urgent'],
            'due_at' => ['nullable', 'date'],
            'work_location_id' => ['nullable', 'integer', 'exists:work_locations,id'],
            'employee_ids' => ['required', 'array', 'min:1'],
            'employee_ids.*' => ['integer', 'exists:users,id'],
        ], [
            'title.required' => 'Judul tugas wajib diisi.',
            'priority.in' => 'Prioritas tidak valid.',
            'employee_ids.required' => 'Pilih minimal satu penerima tugas.',
            'employee_ids.min' => 'Pilih minimal satu penerima tugas.',
        ]);

        $recipients = collect($data['employee_ids'])->map(fn ($id) => (int) $id)->unique()->values();
        $this->ensureRecipientsAllowed($actor, $recipients);

        $task = Task::create([
            'title' => trim($data['title']),
            'description' => filled($data['description'] ?? null) ? trim($data['description']) : null,
            'priority' => $data['priority'],
            'due_at' => $data['due_at'] ?? null,
            'work_location_id' => $data['work_location_id'] ?? null,
            'created_by' => $actor->id,
        ]);

        foreach ($recipients as $employeeId) {
            TaskAssignment::create([
                'task_id' => $task->id,
                'employee_id' => $employeeId,
                'status' => 'todo',
            ]);

            Notifier::send(
                $employeeId,
                'task',
                'Tugas baru',
                $task->title.' dari '.$actor->name.'.',
                '/tasks/'.$task->id,
            );
        }

        AuditLogger::log($actor, 'task.create', 'task', $task->id);

        return ApiResponse::success(
            $this->present($this->load($task->fresh()), $actor),
            'Tugas berhasil dibuat',
            status: 201,
        );
    }

    public function update(Request $request, Task $task): JsonResponse
    {
        $actor = $request->user();
        $task = $this->load($task);

        if ($actor->role === 'supervisor'
            && $task->created_by !== $actor->id
            && $this->visibleAssignments($task, $actor)->isEmpty()) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $data = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'priority' => ['required', 'in:low,medium,high,urgent'],
            'due_at' => ['nullable', 'date'],
            'work_location_id' => ['nullable', 'integer', 'exists:work_locations,id'],
        ], [
            'title.required' => 'Judul tugas wajib diisi.',
            'priority.in' => 'Prioritas tidak valid.',
        ]);

        $task->update([
            'title' => trim($data['title']),
            'description' => filled($data['description'] ?? null) ? trim($data['description']) : null,
            'priority' => $data['priority'],
            'due_at' => $data['due_at'] ?? null,
            'work_location_id' => $data['work_location_id'] ?? null,
        ]);

        AuditLogger::log($actor, 'task.update', 'task', $task->id);

        return ApiResponse::success(
            $this->present($this->load($task->fresh()), $actor),
            'Tugas berhasil diperbarui',
        );
    }

    public function assign(Request $request, Task $task): JsonResponse
    {
        $actor = $request->user();
        $task = $this->load($task);

        if ($actor->role === 'supervisor'
            && $task->created_by !== $actor->id
            && $this->visibleAssignments($task, $actor)->isEmpty()) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $data = $request->validate([
            'employee_ids' => ['required', 'array', 'min:1'],
            'employee_ids.*' => ['integer', 'exists:users,id'],
        ], [
            'employee_ids.required' => 'Pilih minimal satu penerima tugas.',
            'employee_ids.min' => 'Pilih minimal satu penerima tugas.',
        ]);

        $recipients = collect($data['employee_ids'])->map(fn ($id) => (int) $id)->unique()->values();
        $this->ensureRecipientsAllowed($actor, $recipients);

        $existing = TaskAssignment::where('task_id', $task->id)
            ->whereIn('employee_id', $recipients)
            ->pluck('employee_id');

        if ($existing->isNotEmpty()) {
            throw ValidationException::withMessages([
                'employee_ids' => ['Sebagian karyawan sudah menerima tugas ini.'],
            ]);
        }

        foreach ($recipients as $employeeId) {
            TaskAssignment::create([
                'task_id' => $task->id,
                'employee_id' => $employeeId,
                'status' => 'todo',
            ]);

            Notifier::send(
                $employeeId,
                'task',
                'Tugas baru',
                $task->title.' dari '.$actor->name.'.',
                '/tasks/'.$task->id,
            );
        }

        AuditLogger::log($actor, 'task.assign', 'task', $task->id);

        return ApiResponse::success(
            $this->present($this->load($task->fresh()), $actor),
            'Penerima tugas ditambahkan',
            status: 201,
        );
    }

    private function list(Request $request, bool $mine): JsonResponse
    {
        $actor = $request->user();
        $scope = UserScope::employeeIds($actor);

        $query = Task::query()->with([
            'workLocation',
            'creator',
            'assignments.employee',
            'assignments.attachments',
            'assignments.comments',
        ]);

        if ($mine || $actor->role === 'employee') {
            $query->whereHas('assignments', fn (Builder $q) => $q->where('employee_id', $actor->id));
        } elseif ($actor->role === 'supervisor') {
            $query->where(function (Builder $q) use ($actor, $scope) {
                $q->where('created_by', $actor->id)
                    ->orWhereHas('assignments', fn (Builder $a) => $a->whereIn('employee_id', $scope));
            });
        }

        if ($priority = $request->query('priority')) {
            $query->where('priority', $priority);
        }

        if ($status = $request->query('status')) {
            $query->whereHas('assignments', function (Builder $q) use ($status, $mine, $actor, $scope) {
                $q->where('status', $status);

                if ($mine || $actor->role === 'employee') {
                    $q->where('employee_id', $actor->id);
                } elseif ($actor->role === 'supervisor') {
                    $q->whereIn('employee_id', $scope);
                }
            });
        }

        if ($deadline = $request->query('deadline')) {
            $now = now();

            if ($deadline === 'overdue') {
                $query->whereNotNull('due_at')
                    ->where('due_at', '<', $now)
                    ->whereHas('assignments', fn (Builder $q) => $q->where('status', '!=', 'approved'));
            } elseif ($deadline === 'today') {
                $query->whereDate('due_at', Carbon::today());
            } elseif ($deadline === 'week') {
                $query->where('due_at', '>', $now->copy()->subDay())
                    ->where('due_at', '<', $now->copy()->addDays(7));
            }
        }

        $items = $query
            ->orderByRaw('due_at IS NULL')
            ->orderBy('due_at')
            ->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (Task $task) => $this->present($this->loadRelations($task), $actor),
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    private function ensureRecipientsAllowed(User $actor, $recipients): void
    {
        $scope = UserScope::employeeIds($actor);

        if ($recipients->contains(fn (int $id) => ! $scope->contains($id))) {
            throw new \App\Exceptions\ApiException(
                'Ada penerima tugas di luar cakupan tim Anda.',
                403,
            );
        }

        $inactive = User::whereIn('id', $recipients)->where('is_active', false)->exists();

        if ($inactive) {
            throw ValidationException::withMessages([
                'employee_ids' => ['Karyawan nonaktif tidak dapat menerima tugas.'],
            ]);
        }
    }

    private function load(Task $task): Task
    {
        return $task->load(['workLocation', 'creator', 'assignments.employee', 'assignments.attachments', 'assignments.comments']);
    }

    private function loadRelations(Task $task): Task
    {
        return $task->relationLoaded('assignments') && $task->assignments->first()?->relationLoaded('employee')
            ? $task
            : $task->load(['workLocation', 'creator', 'assignments.employee', 'assignments.attachments', 'assignments.comments']);
    }

    /**
     * @return \Illuminate\Support\Collection<int, TaskAssignment>
     */
    private function visibleAssignments(Task $task, User $actor)
    {
        if (in_array($actor->role, ['owner', 'hr'], true)) {
            return $task->assignments;
        }

        $scope = UserScope::employeeIds($actor);

        return $task->assignments
            ->filter(fn (TaskAssignment $assignment) => $scope->contains($assignment->employee_id))
            ->values();
    }

    /**
     * @return array<string, mixed>
     */
    private function present(Task $task, User $actor): array
    {
        $task->setRelation('assignments', $this->visibleAssignments($task, $actor));

        return Presenter::task($task);
    }
}
