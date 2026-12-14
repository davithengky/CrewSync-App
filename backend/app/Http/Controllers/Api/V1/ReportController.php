<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\LeaveRequest;
use App\Models\PerformanceReview;
use App\Models\Schedule;
use App\Models\TaskAssignment;
use App\Services\AttendanceBoard;
use App\Support\ApiResponse;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

class ReportController extends Controller
{
    public function __construct(private readonly AttendanceBoard $board) {}

    public function show(Request $request, string $type): JsonResponse
    {
        $actor = $request->user();
        $ids = UserScope::employeeIds($actor);
        $now = now();
        $today = Carbon::today();

        $from = Carbon::parse($request->query('from', $today->copy()->subDays($type === 'schedules' ? 7 : 30)->toDateString()))
            ->startOfDay();
        $to = Carbon::parse($request->query('to', $today->copy()->addDays($type === 'schedules' ? 14 : 0)->toDateString()))
            ->startOfDay();

        $departmentId = $request->query('department_id');
        $locationId = $request->query('location_id');
        $employeeId = $request->query('employee_id');
        $status = (string) $request->query('status', '');

        [$columns, $rows, $summary, $chartType, $chart] = match ($type) {
            'attendance' => $this->attendance(
                $ids, $now, $from, $to, $departmentId, $locationId, $employeeId, $status,
            ),
            'schedules' => $this->schedules(
                $ids, $from, $to, $departmentId, $locationId, $employeeId, $status,
            ),
            'tasks' => $this->tasks($ids, $departmentId, $employeeId, $status),
            'leave' => $this->leave($ids, $departmentId, $employeeId, $status),
            default => $this->performance($ids, $departmentId, $employeeId),
        };

        $page = max(1, (int) $request->query('page', 1));
        $perPage = max(1, (int) $request->query('per_page', 10));
        $total = count($rows);
        $slice = array_slice($rows, ($page - 1) * $perPage, $perPage);

        return ApiResponse::success(
            [
                'summary' => $summary,
                'chart' => ['type' => $chartType, 'items' => $chart],
                'columns' => $columns,
                'rows' => $slice,
            ],
            meta: [
                'page' => $page,
                'per_page' => $perPage,
                'total' => $total,
                'last_page' => max(1, (int) ceil($total / $perPage)),
            ],
        );
    }

    /**
     * @param  Collection<int, int>  $ids
     * @return array{0: array<int, string>, 1: array<int, array<int, string>>, 2: array<int, array<string, mixed>>, 3: string, 4: array<int, array<string, mixed>>}
     */
    private function attendance(
        Collection $ids,
        Carbon $now,
        Carbon $from,
        Carbon $to,
        $departmentId,
        $locationId,
        $employeeId,
        string $status,
    ): array {
        $query = Schedule::query()
            ->with(['employee.department', 'shift', 'workLocation', 'attendance'])
            ->whereIn('employee_id', $ids)
            ->whereIn('status', ['published', 'completed'])
            ->whereDate('work_date', '>=', $from)
            ->whereDate('work_date', '<=', $to)
            ->where('start_at', '<', $now);

        if ($employeeId) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($departmentId) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        if ($locationId) {
            $query->where('work_location_id', (int) $locationId);
        }

        $rows = $query->get()
            ->map(fn (Schedule $schedule) => Presenter::attendanceRow($schedule));

        if ($status !== '') {
            $rows = $rows->filter(fn (array $row) => $row['status'] === $status);
        }

        $rows = $rows->sortByDesc(fn (array $row) => $row['schedule']['start_at'])->values();

        $counts = $this->counts($rows->pluck('status'));

        $table = $rows->map(fn (array $row) => [
            (string) $row['employee']['name'],
            $this->dmy(Carbon::parse($row['schedule']['work_date'])),
            (string) $row['schedule']['shift']['name'],
            $row['check_in_at'] === null ? '-' : Carbon::parse($row['check_in_at'])->format('H:i'),
            $row['check_out_at'] === null ? '-' : Carbon::parse($row['check_out_at'])->format('H:i'),
            $this->cap($row['status']),
        ])->all();

        return [
            ['Karyawan', 'Tanggal', 'Shift', 'Masuk', 'Pulang', 'Status'],
            $table,
            $this->kvPairs([
                ['Total jadwal', $rows->count()],
                ['Tepat waktu', ($counts['present'] ?? 0) + ($counts['corrected'] ?? 0)],
                ['Terlambat', $counts['late'] ?? 0],
                ['Tidak hadir', $counts['absent'] ?? 0],
            ]),
            'donut',
            $this->kvPairs([
                ['Tepat waktu', ($counts['present'] ?? 0) + ($counts['corrected'] ?? 0)],
                ['Terlambat', $counts['late'] ?? 0],
                ['Tidak hadir', $counts['absent'] ?? 0],
                ['Tidak lengkap', $counts['incomplete'] ?? 0],
            ]),
        ];
    }

    /**
     * @param  Collection<int, int>  $ids
     * @return array{0: array<int, string>, 1: array<int, array<int, string>>, 2: array<int, array<string, mixed>>, 3: string, 4: array<int, array<string, mixed>>}
     */
    private function schedules(
        Collection $ids,
        Carbon $from,
        Carbon $to,
        $departmentId,
        $locationId,
        $employeeId,
        string $status,
    ): array {
        $query = Schedule::query()
            ->with(['employee', 'shift', 'workLocation'])
            ->whereIn('employee_id', $ids)
            ->whereDate('work_date', '>=', $from)
            ->whereDate('work_date', '<=', $to);

        if ($employeeId) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($departmentId) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        if ($locationId) {
            $query->where('work_location_id', (int) $locationId);
        }

        if ($status !== '') {
            $query->where('status', $status);
        }

        $items = $query->orderBy('start_at')->get();
        $counts = $this->counts($items->pluck('status'));

        $table = $items->map(fn (Schedule $schedule) => [
            (string) $schedule->employee?->name,
            $this->dmy($schedule->work_date),
            (string) $schedule->shift?->name,
            (string) $schedule->workLocation?->name,
            $schedule->start_at->format('H:i').'–'.$schedule->end_at->format('H:i'),
            $this->cap($schedule->status),
        ])->all();

        return [
            ['Karyawan', 'Tanggal', 'Shift', 'Lokasi', 'Jam', 'Status'],
            $table,
            $this->kvPairs([
                ['Total jadwal', $items->count()],
                ['Published', $counts['published'] ?? 0],
                ['Draft', $counts['draft'] ?? 0],
                ['Cancelled', $counts['cancelled'] ?? 0],
            ]),
            'bar',
            $this->countChart($counts),
        ];
    }

    /**
     * @param  Collection<int, int>  $ids
     * @return array{0: array<int, string>, 1: array<int, array<int, string>>, 2: array<int, array<string, mixed>>, 3: string, 4: array<int, array<string, mixed>>}
     */
    private function tasks(Collection $ids, $departmentId, $employeeId, string $status): array
    {
        $query = TaskAssignment::query()
            ->with(['task', 'employee'])
            ->whereIn('employee_id', $ids);

        if ($employeeId) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($departmentId) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        if ($status !== '') {
            $query->where('status', $status);
        }

        $items = $query->get();
        $counts = $this->counts($items->pluck('status'));

        $table = $items->map(function (TaskAssignment $assignment) {
            $task = $assignment->task;
            $due = $task?->due_at;

            return [
                (string) $task?->title,
                (string) $assignment->employee?->name,
                $this->cap((string) $task?->priority),
                $due === null ? '-' : $this->dmy($due).' '.$due->format('H:i'),
                $this->cap($assignment->status),
            ];
        })->all();

        return [
            ['Tugas', 'Karyawan', 'Prioritas', 'Deadline', 'Status'],
            $table,
            $this->kvPairs([
                ['Total penugasan', $items->count()],
                ['Disetujui', $counts['approved'] ?? 0],
                ['Menunggu review', $counts['submitted'] ?? 0],
                ['Berjalan', ($counts['in_progress'] ?? 0) + ($counts['todo'] ?? 0)],
            ]),
            'bar',
            $this->countChart($counts),
        ];
    }

    /**
     * @param  Collection<int, int>  $ids
     * @return array{0: array<int, string>, 1: array<int, array<int, string>>, 2: array<int, array<string, mixed>>, 3: string, 4: array<int, array<string, mixed>>}
     */
    private function leave(Collection $ids, $departmentId, $employeeId, string $status): array
    {
        $query = LeaveRequest::query()
            ->with(['employee', 'leaveType'])
            ->whereIn('employee_id', $ids);

        if ($employeeId) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($departmentId) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        if ($status !== '') {
            $query->where('status', $status);
        }

        $items = $query->orderByDesc('created_at')->get();
        $counts = $this->counts($items->pluck('status'));

        $table = $items->map(fn (LeaveRequest $leave) => [
            (string) $leave->employee?->name,
            (string) $leave->leaveType?->name,
            $this->dmy($leave->start_date).' – '.$this->dmy($leave->end_date),
            (string) ($leave->days ?? 0),
            $this->cap($leave->status),
        ])->all();

        return [
            ['Karyawan', 'Jenis', 'Periode', 'Hari', 'Status'],
            $table,
            $this->kvPairs([
                ['Total pengajuan', $items->count()],
                ['Pending', $counts['pending'] ?? 0],
                ['Approved', $counts['approved'] ?? 0],
                ['Rejected', $counts['rejected'] ?? 0],
            ]),
            'bar',
            $this->countChart($counts),
        ];
    }

    /**
     * @param  Collection<int, int>  $ids
     * @return array{0: array<int, string>, 1: array<int, array<int, string>>, 2: array<int, array<string, mixed>>, 3: string, 4: array<int, array<string, mixed>>}
     */
    private function performance(Collection $ids, $departmentId, $employeeId): array
    {
        $query = PerformanceReview::query()
            ->with(['employee', 'reviewer'])
            ->whereIn('employee_id', $ids);

        if ($employeeId) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($departmentId) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        $items = $query->orderByDesc('period_end')->get();

        $table = $items->map(fn (PerformanceReview $review) => [
            (string) $review->employee?->name,
            $this->dmy($review->period_start).' – '.$this->dmy($review->period_end),
            number_format((float) $review->total_score, 1, '.', ''),
            (string) $review->reviewer?->name,
        ])->all();

        $average = $items->isEmpty()
            ? 0.0
            : $items->avg(fn (PerformanceReview $review) => (float) $review->total_score);

        $chart = $items->map(fn (PerformanceReview $review) => [
            'label' => explode(' ', (string) $review->employee?->name)[0],
            'value' => (int) round((float) $review->total_score),
        ])->all();

        return [
            ['Karyawan', 'Periode', 'Skor', 'Penilai'],
            $table,
            $this->kvPairs([
                ['Total review', $items->count()],
                ['Rata-rata skor', number_format($average, 1, '.', '')],
            ]),
            'bar',
            $chart,
        ];
    }

    /**
     * @param  Collection<int, string>  $statuses
     * @return array<string, int>
     */
    private function counts(Collection $statuses): array
    {
        $map = [];

        foreach ($statuses as $status) {
            $map[$status] = ($map[$status] ?? 0) + 1;
        }

        return $map;
    }

    /**
     * @param  array<string, int>  $counts
     * @return array<int, array<string, mixed>>
     */
    private function countChart(array $counts): array
    {
        $items = [];

        foreach ($counts as $status => $value) {
            $items[] = ['label' => $this->cap($status), 'value' => $value];
        }

        return $items;
    }

    /**
     * @param  array<int, array{0: string, 1: int}>  $pairs
     * @return array<int, array<string, mixed>>
     */
    private function kvPairs(array $pairs): array
    {
        return array_map(fn (array $pair) => ['label' => $pair[0], 'value' => $pair[1]], $pairs);
    }

    private function dmy(Carbon $date): string
    {
        return $date->translatedFormat('d M Y');
    }

    private function cap(string $value): string
    {
        return ucwords(str_replace('_', ' ', $value));
    }
}
