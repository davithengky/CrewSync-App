<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\Schedule;
use App\Services\AttendanceService;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class AttendanceController extends Controller
{
    public function __construct(private readonly AttendanceService $attendance) {}

    public function checkIn(Request $request): JsonResponse
    {
        $record = $this->attendance->checkIn($request->user(), $request->all());

        $schedule = $this->loadSchedule($record->schedule_id);

        return ApiResponse::success(
            Presenter::attendanceRow($schedule),
            'Check-in berhasil',
            status: 201,
        );
    }

    public function checkOut(Request $request): JsonResponse
    {
        $record = $this->attendance->checkOut($request->user(), $request->all());

        $schedule = $this->loadSchedule($record->schedule_id);

        return ApiResponse::success(
            Presenter::attendanceRow($schedule),
            'Check-out berhasil',
            status: 201,
        );
    }

    public function mine(Request $request): JsonResponse
    {
        $now = now();

        $query = Schedule::query()
            ->with(['employee.department', 'shift', 'workLocation', 'attendance'])
            ->where('employee_id', $request->user()->id)
            ->whereIn('status', ['published', 'completed'])
            ->where('start_at', '<', $now);

        if ($from = $request->query('from')) {
            $query->whereDate('work_date', '>=', $from);
        }

        if ($to = $request->query('to')) {
            $query->whereDate('work_date', '<=', $to);
        }

        $rows = $query->orderByDesc('start_at')
            ->get()
            ->map(fn (Schedule $schedule) => Presenter::attendanceRow($schedule));

        if ($status = $request->query('status')) {
            $rows = $rows->filter(fn (array $row) => $row['status'] === $status)->values();
        }

        [$data, $meta] = Listing::paginate($rows, $request, fn (array $row) => $row);

        return ApiResponse::success($data, meta: $meta);
    }

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $ids = UserScope::employeeIds($actor);
        $day = Carbon::parse($request->query('date', 'today'))->startOfDay();

        $baseRows = $this->rowsForDay($day, $ids);

        $rows = $baseRows;

        if ($departmentId = $request->query('department_id')) {
            $rows = $rows->filter(fn (array $row) => ($row['department']['id'] ?? null) === (int) $departmentId)->values();
        }

        if ($locationId = $request->query('location_id')) {
            $rows = $rows->filter(
                fn (array $row) => ($row['schedule']['work_location']['id'] ?? null) === (int) $locationId,
            )->values();
        }

        if ($status = $request->query('status')) {
            $rows = $rows->filter(fn (array $row) => $row['status'] === $status)->values();
        }

        $rows = $rows->sortBy(fn (array $row) => $row['schedule']['start_at'])->values();

        [$data, $meta] = Listing::paginate(
            $rows,
            $request,
            fn (array $row) => $row,
            extra: ['summary' => $this->stats($baseRows)],
        );

        return ApiResponse::success($data, meta: $meta);
    }

    public function show(Request $request, Attendance $attendance): JsonResponse
    {
        $actor = $request->user();

        if (! UserScope::has($actor, $attendance->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $schedule = $this->loadSchedule($attendance->schedule_id);

        $row = Presenter::attendanceRow($schedule);

        $corrections = $attendance->corrections()
            ->with(['employee', 'reviewer', 'attendance.schedule.shift'])
            ->orderByDesc('created_at')
            ->get()
            ->map(fn ($correction) => Presenter::correction($correction))
            ->all();

        return ApiResponse::success([...$row, 'corrections' => $corrections]);
    }

    /**
     * @param  \Illuminate\Support\Collection<int, int>  $employeeIds
     * @return \Illuminate\Support\Collection<int, array<string, mixed>>
     */
    private function rowsForDay(Carbon $day, $employeeIds)
    {
        return Schedule::query()
            ->with(['employee.department', 'shift', 'workLocation', 'attendance'])
            ->whereIn('employee_id', $employeeIds)
            ->whereIn('status', ['published', 'completed'])
            ->whereDate('work_date', $day)
            ->orderBy('start_at')
            ->get()
            ->map(fn (Schedule $schedule) => Presenter::attendanceRow($schedule))
            ->values();
    }

    /**
     * @param  \Illuminate\Support\Collection<int, array<string, mixed>>  $rows
     * @return array<string, int>
     */
    private function stats($rows): array
    {
        $count = fn (array $statuses) => $rows->filter(
            fn (array $row) => in_array($row['status'], $statuses, true),
        )->count();

        return [
            'present' => $count(['present', 'corrected']),
            'late' => $count(['late']),
            'absent' => $count(['absent']),
            'incomplete' => $count(['incomplete']),
        ];
    }

    private function loadSchedule(int $scheduleId): Schedule
    {
        return Schedule::with(['employee.department', 'shift', 'workLocation', 'attendance'])
            ->findOrFail($scheduleId);
    }
}
