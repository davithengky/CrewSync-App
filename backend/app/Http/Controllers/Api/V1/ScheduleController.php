<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\Schedule;
use App\Models\ScheduleHistory;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\Notifier;
use App\Services\ScheduleService;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
    public function __construct(private readonly ScheduleService $schedules) {}

    public function index(Request $request): JsonResponse
    {
        return $this->listFor($request, UserScope::employeeIds($request->user()));
    }

    public function team(Request $request): JsonResponse
    {
        return $this->listFor($request, UserScope::employeeIds($request->user()));
    }

    public function mine(Request $request): JsonResponse
    {
        $request->merge(['hide_draft' => true]);

        return $this->listFor($request, collect([$request->user()->id]), hideDraft: true);
    }

    public function show(Request $request, Schedule $schedule): JsonResponse
    {
        if (! UserScope::has($request->user(), $schedule->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($request->user()->role === 'employee' && $schedule->status === 'draft') {
            return ApiResponse::error('Jadwal tidak ditemukan.', 404);
        }

        return ApiResponse::success(Presenter::schedule($this->load($schedule), detail: true));
    }

    public function store(Request $request): JsonResponse
    {
        $payload = $this->schedules->build($request->all());

        $schedule = Schedule::create([
            ...$payload,
            'status' => 'draft',
            'published_at' => null,
            'created_by' => $request->user()->id,
        ]);

        ScheduleHistory::create([
            'schedule_id' => $schedule->id,
            'changed_by' => $request->user()->id,
            'action' => 'created',
        ]);

        AuditLogger::log($request->user(), 'schedule.create', 'schedule', $schedule->id);

        return ApiResponse::success(
            Presenter::schedule($this->load($schedule), detail: true),
            'Jadwal disimpan sebagai draft',
            status: 201,
        );
    }

    public function update(Request $request, Schedule $schedule): JsonResponse
    {
        if (in_array($schedule->status, ['cancelled', 'completed'], true)) {
            return ApiResponse::error('Jadwal '.$schedule->status.' tidak dapat diubah.', 422);
        }

        $payload = $this->schedules->build($request->all(), $schedule->id);
        $schedule->update($payload);

        $reason = trim((string) $request->input('reason', ''));

        ScheduleHistory::create([
            'schedule_id' => $schedule->id,
            'changed_by' => $request->user()->id,
            'action' => 'updated',
            'reason' => $reason === '' ? null : $reason,
        ]);

        if ($schedule->status === 'published') {
            Notifier::send(
                $schedule->employee_id,
                'schedule',
                'Perubahan jadwal',
                sprintf(
                    'Jadwal %s diubah menjadi %s–%s.',
                    $schedule->work_date->translatedFormat('d M Y'),
                    $schedule->start_at->format('H:i'),
                    $schedule->end_at->format('H:i'),
                ),
                '/schedules/'.$schedule->id,
            );
        }

        AuditLogger::log($request->user(), 'schedule.update', 'schedule', $schedule->id);

        return ApiResponse::success(
            Presenter::schedule($this->load($schedule->fresh()), detail: true),
            'Jadwal berhasil diperbarui',
        );
    }

    public function publish(Request $request, Schedule $schedule): JsonResponse
    {
        if ($schedule->status !== 'draft') {
            return ApiResponse::error('Hanya jadwal berstatus draft yang dapat dipublikasikan.', 422);
        }

        $schedule->update(['status' => 'published', 'published_at' => now()]);

        ScheduleHistory::create([
            'schedule_id' => $schedule->id,
            'changed_by' => $request->user()->id,
            'action' => 'published',
        ]);

        Notifier::send(
            $schedule->employee_id,
            'schedule',
            'Jadwal baru',
            sprintf(
                'Anda dijadwalkan %s, %s–%s.',
                $schedule->work_date->translatedFormat('d M Y'),
                $schedule->start_at->format('H:i'),
                $schedule->end_at->format('H:i'),
            ),
            '/schedules/'.$schedule->id,
        );

        AuditLogger::log($request->user(), 'schedule.publish', 'schedule', $schedule->id);

        return ApiResponse::success(
            Presenter::schedule($this->load($schedule->fresh()), detail: true),
            'Jadwal dipublikasikan',
        );
    }

    public function cancel(Request $request, Schedule $schedule): JsonResponse
    {
        if (! in_array($schedule->status, ['draft', 'published'], true)) {
            return ApiResponse::error('Jadwal ini tidak dapat dibatalkan.', 422);
        }

        $wasPublished = $schedule->status === 'published';
        $schedule->update(['status' => 'cancelled']);

        $reason = trim((string) $request->input('reason', ''));

        ScheduleHistory::create([
            'schedule_id' => $schedule->id,
            'changed_by' => $request->user()->id,
            'action' => 'cancelled',
            'reason' => $reason === '' ? null : $reason,
        ]);

        if ($wasPublished) {
            Notifier::send(
                $schedule->employee_id,
                'schedule',
                'Jadwal dibatalkan',
                sprintf(
                    'Jadwal %s dibatalkan.%s',
                    $schedule->work_date->translatedFormat('d M Y'),
                    $reason === '' ? '' : ' Alasan: '.$reason,
                ),
                '/schedules/'.$schedule->id,
            );
        }

        AuditLogger::log($request->user(), 'schedule.cancel', 'schedule', $schedule->id);

        return ApiResponse::success(
            Presenter::schedule($this->load($schedule->fresh()), detail: true),
            'Jadwal dibatalkan',
        );
    }

    public function destroy(Request $request, Schedule $schedule): JsonResponse
    {
        if ($schedule->status !== 'draft') {
            return ApiResponse::error('Hanya draft jadwal yang dapat dihapus. Gunakan pembatalan untuk jadwal lain.', 422);
        }

        if (Attendance::where('schedule_id', $schedule->id)->exists()) {
            return ApiResponse::error('Jadwal sudah memiliki transaksi absensi.', 422);
        }

        $schedule->delete();

        AuditLogger::log($request->user(), 'schedule.delete', 'schedule', $schedule->id);

        return ApiResponse::success(null, 'Draft jadwal dihapus');
    }

    /**
     * @param  \Illuminate\Support\Collection<int, int>  $employeeIds
     */
    private function listFor(Request $request, $employeeIds, bool $hideDraft = false): JsonResponse
    {
        $query = Schedule::query()
            ->with(['employee.department', 'shift', 'workLocation', 'creator', 'attendance'])
            ->whereIn('employee_id', $employeeIds);

        if ($hideDraft) {
            $query->where('status', '!=', 'draft');
        }

        $this->applyFilters($query, $request);

        $items = $query->orderBy('start_at')->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (Schedule $schedule) => Presenter::schedule($schedule),
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    private function applyFilters(Builder $query, Request $request): void
    {
        if ($from = $request->query('from')) {
            $query->whereDate('work_date', '>=', $from);
        }

        if ($to = $request->query('to')) {
            $query->whereDate('work_date', '<=', $to);
        }

        if ($date = $request->query('date')) {
            $day = \Carbon\Carbon::parse($date)->startOfDay();

            $query->where('start_at', '<', $day->copy()->addDay())
                ->where('end_at', '>', $day);
        }

        if ($employeeId = $request->query('employee_id')) {
            $query->where('employee_id', (int) $employeeId);
        }

        if ($locationId = $request->query('location_id')) {
            $query->where('work_location_id', (int) $locationId);
        }

        if ($departmentId = $request->query('department_id')) {
            $query->whereHas('employee', fn (Builder $q) => $q->where('department_id', (int) $departmentId));
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }
    }

    private function load(Schedule $schedule): Schedule
    {
        return $schedule->load([
            'employee.department',
            'shift',
            'workLocation',
            'creator',
            'attendance',
            'histories.user',
        ]);
    }
}
