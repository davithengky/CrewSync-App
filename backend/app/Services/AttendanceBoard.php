<?php

namespace App\Services;

use App\Models\Schedule;
use App\Support\Presenter;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * Menyusun baris absensi harian (jadwal + transaksi + status turunan)
 * untuk dashboard dan laporan.
 */
class AttendanceBoard
{
    /**
     * @param  \Illuminate\Support\Collection<int, int>  $employeeIds
     * @return \Illuminate\Support\Collection<int, array<string, mixed>>
     */
    public function rowsForDay(Carbon $day, Collection $employeeIds): Collection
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
    public function stats(Collection $rows): array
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
}
