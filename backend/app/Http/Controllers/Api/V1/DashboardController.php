<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Department;
use App\Models\LeaveRequest;
use App\Models\PerformanceReview;
use App\Models\Schedule;
use App\Models\TaskAssignment;
use App\Models\User;
use App\Services\AttendanceBoard;
use App\Support\ApiResponse;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class DashboardController extends Controller
{
    public function __construct(private readonly AttendanceBoard $board) {}

    public function show(Request $request, string $role): JsonResponse
    {
        $actor = $request->user();

        if ($actor->role !== $role) {
            return ApiResponse::error('Anda tidak memiliki akses ke fitur ini.', 403);
        }

        return match ($role) {
            'owner' => ApiResponse::success($this->owner($actor)),
            'hr' => ApiResponse::success($this->hr($actor)),
            'supervisor' => ApiResponse::success($this->supervisor($actor)),
            default => ApiResponse::success($this->employee($actor)),
        };
    }

    /**
     * @return array<string, mixed>
     */
    private function owner(User $actor): array
    {
        $today = Carbon::today();
        $rows = $this->board->rowsForDay($today, UserScope::employeeIds($actor));
        $stats = $this->board->stats($rows);

        $taskCounts = TaskAssignment::query()
            ->selectRaw('status, COUNT(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');

        $taskMap = [];
        $taskTotal = 0;

        foreach (['todo', 'in_progress', 'submitted', 'revision_requested', 'approved'] as $status) {
            $value = (int) ($taskCounts[$status] ?? 0);
            $taskMap[$status] = $value;
            $taskTotal += $value;
        }

        $departments = Department::where('is_active', true)->orderBy('name')->get()->map(function (Department $department) {
            $members = User::where('department_id', $department->id)->where('is_active', true)->get();
            $present = $this->board->rowsForDay(Carbon::today(), $members->pluck('id'))
                ->filter(fn (array $row) => in_array($row['status'], ['present', 'late', 'corrected'], true))
                ->count();

            return [
                'name' => $department->name,
                'employees' => $members->count(),
                'present_today' => $present,
            ];
        })->all();

        $recent = AuditLog::with('actor')
            ->orderByDesc('created_at')
            ->limit(6)
            ->get()
            ->map(fn (AuditLog $log) => [
                'title' => $this->cap(str_replace('.', '_', $log->action)),
                'description' => 'oleh '.($log->actor?->name ?? 'System'),
                'type' => explode('.', $log->action)[0],
                'created_at' => $log->created_at?->toIso8601String(),
            ])->all();

        return [
            'total_employees' => User::count(),
            'active_employees' => User::where('is_active', true)->count(),
            'present_today' => $stats['present'] + $stats['late'],
            'late_today' => $stats['late'],
            'active_tasks' => $taskTotal - $taskMap['approved'],
            'attendance' => $stats,
            'schedules' => [
                'today' => $rows->count(),
                'draft' => Schedule::where('status', 'draft')->count(),
                'cancelled' => Schedule::where('status', 'cancelled')->count(),
                'published' => Schedule::where('status', 'published')->count(),
            ],
            'tasks' => $taskMap,
            'departments' => $departments,
            'recent_activities' => $recent,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function hr(User $actor): array
    {
        $today = Carbon::today();
        $rows = $this->board->rowsForDay($today, UserScope::employeeIds($actor));

        return [
            'total_employees' => User::count(),
            'active_employees' => User::where('is_active', true)->count(),
            'schedules_today' => $rows->count(),
            'draft_schedules' => Schedule::where('status', 'draft')
                ->whereDate('work_date', '>=', $today)
                ->count(),
            'pending_leaves' => LeaveRequest::where('status', 'pending')->count(),
            'attendance' => $this->board->stats($rows),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function supervisor(User $actor): array
    {
        $ids = UserScope::subordinates($actor);
        $rows = $this->board->rowsForDay(Carbon::today(), $ids);
        $stats = $this->board->stats($rows);

        $live = TaskAssignment::whereIn('employee_id', $ids)
            ->where('status', '!=', 'approved');

        $canApprove = $actor->hasPermission('leave.approve');

        return [
            'team_count' => $ids->count(),
            'present_today' => $stats['present'] + $stats['late'],
            'late_today' => $stats['late'],
            'active_tasks' => (clone $live)->count(),
            'pending_task_reviews' => (clone $live)->where('status', 'submitted')->count(),
            'can_approve_leave' => $canApprove,
            'pending_leave_approvals' => $canApprove
                ? LeaveRequest::where('status', 'pending')->whereIn('employee_id', $ids)->count()
                : 0,
            'attendance' => $stats,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function employee(User $actor): array
    {
        $mine = TaskAssignment::with('task')
            ->where('employee_id', $actor->id)
            ->where('status', '!=', 'approved')
            ->get();

        $next = null;

        foreach ($mine as $assignment) {
            $due = $assignment->task?->due_at;

            if ($due === null) {
                continue;
            }

            if ($next === null || $due->lessThan($next['due'])) {
                $next = [
                    'due' => $due,
                    'payload' => [
                        'task_id' => $assignment->task_id,
                        'title' => $assignment->task->title,
                        'due_at' => $due->toIso8601String(),
                    ],
                ];
            }
        }

        $leaves = LeaveRequest::where('employee_id', $actor->id)->get();

        $review = PerformanceReview::where('employee_id', $actor->id)
            ->orderByDesc('period_end')
            ->first();

        $past = Schedule::with(['employee.department', 'shift', 'workLocation', 'attendance'])
            ->where('employee_id', $actor->id)
            ->where('status', 'completed')
            ->get()
            ->map(fn (Schedule $schedule) => Presenter::attendanceRow($schedule));

        $present = $past->filter(
            fn (array $row) => in_array($row['status'], ['present', 'late', 'corrected'], true),
        )->count();

        return [
            'active_tasks' => $mine->count(),
            'revision_tasks' => $mine->where('status', 'revision_requested')->count(),
            'next_deadline' => $next['payload'] ?? null,
            'leave' => [
                'pending' => $leaves->where('status', 'pending')->count(),
                'approved' => $leaves->where('status', 'approved')->count(),
                'rejected' => $leaves->where('status', 'rejected')->count(),
            ],
            'performance' => $review === null
                ? null
                : [
                    'total_score' => $review->total_score,
                    'period_end' => $review->period_end->format('Y-m-d'),
                ],
            'attendance_rate' => $past->isEmpty()
                ? null
                : (int) round($present * 100 / $past->count()),
        ];
    }

    private function cap(string $value): string
    {
        return ucwords(str_replace('_', ' ', $value));
    }
}
