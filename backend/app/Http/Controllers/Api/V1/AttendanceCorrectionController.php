<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\AttendanceCorrection;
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

class AttendanceCorrectionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $isReviewer = UserScope::canApprove($actor);

        $query = AttendanceCorrection::query()
            ->with(['employee', 'reviewer', 'attendance.schedule.shift', 'attendance.schedule.employee.department']);

        if (! $isReviewer || $request->query('mine') === '1') {
            $query->where('employee_id', $actor->id);
        } else {
            $query->whereIn('employee_id', UserScope::employeeIds($actor));
        }

        if ($attendanceId = $request->query('attendance_id')) {
            $query->where('attendance_id', (int) $attendanceId);
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $items = $query->orderByDesc('created_at')->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (AttendanceCorrection $correction) => Presenter::correction($correction),
            defaultPerPage: 50,
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    public function show(Request $request, AttendanceCorrection $correction): JsonResponse
    {
        $actor = $request->user();

        if ($correction->employee_id !== $actor->id
            && ! UserScope::canReview($actor, $correction->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $correction->load(['employee', 'reviewer', 'attendance.schedule.shift', 'attendance.schedule.employee.department']);

        return ApiResponse::success(Presenter::correction($correction));
    }

    public function store(Request $request, Attendance $attendance): JsonResponse
    {
        $actor = $request->user();

        if ($attendance->employee_id !== $actor->id) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($attendance->status === 'corrected') {
            return ApiResponse::error('Absensi ini sudah dikoreksi.', 422);
        }

        $hasPending = AttendanceCorrection::where('attendance_id', $attendance->id)
            ->where('status', 'pending')
            ->exists();

        if ($hasPending) {
            return ApiResponse::error(
                'Masih ada pengajuan koreksi yang menunggu review untuk absensi ini.',
                409,
            );
        }

        $data = $request->validate([
            'reason' => ['required', 'string', 'max:255'],
            'requested_check_in_at' => ['nullable', 'date'],
            'requested_check_out_at' => ['nullable', 'date'],
        ], [
            'reason.required' => 'Alasan koreksi wajib diisi.',
        ]);

        if (blank($data['requested_check_in_at'] ?? null) && blank($data['requested_check_out_at'] ?? null)) {
            return ApiResponse::error('Data tidak valid', 422, [
                'requested_check_in_at' => ['Isi minimal salah satu jam masuk atau jam keluar yang dikoreksi.'],
            ]);
        }

        if (filled($data['requested_check_in_at'] ?? null)
            && filled($data['requested_check_out_at'] ?? null)
            && strtotime($data['requested_check_out_at']) <= strtotime($data['requested_check_in_at'])) {
            return ApiResponse::error('Data tidak valid', 422, [
                'requested_check_out_at' => ['Jam keluar harus setelah jam masuk.'],
            ]);
        }

        $correction = AttendanceCorrection::create([
            'attendance_id' => $attendance->id,
            'employee_id' => $actor->id,
            'fix_check_in' => filled($data['requested_check_in_at'] ?? null),
            'fix_check_out' => filled($data['requested_check_out_at'] ?? null),
            'requested_check_in_at' => $data['requested_check_in_at'] ?? null,
            'requested_check_out_at' => $data['requested_check_out_at'] ?? null,
            'reason' => trim($data['reason']),
            'status' => 'pending',
        ]);

        $approvers = User::query()
            ->whereIn('role', ['owner', 'hr'])
            ->orWhere(function (Builder $q) use ($attendance) {
                $q->where('role', 'supervisor')
                    ->whereHas('permissions', fn (Builder $p) => $p->where('name', 'leave.approve'))
                    ->whereHas('subordinates', fn (Builder $s) => $s->whereKey($attendance->employee_id));
            })
            ->pluck('id');

        foreach ($approvers as $approverId) {
            Notifier::send(
                $approverId,
                'attendance',
                'Pengajuan koreksi absensi',
                $actor->name.' mengajukan koreksi absensi. Tinjau pengajuan tersebut.',
                '/attendance/corrections',
            );
        }

        AuditLogger::log($actor, 'attendance.correction_request', 'attendance_correction', $correction->id);

        $correction->load(['employee', 'reviewer', 'attendance.schedule.shift', 'attendance.schedule.employee.department']);

        return ApiResponse::success(
            Presenter::correction($correction),
            'Pengajuan koreksi dikirim',
            status: 201,
        );
    }

    public function approve(Request $request, AttendanceCorrection $correction): JsonResponse
    {
        return $this->decide($request, $correction, 'approved');
    }

    public function reject(Request $request, AttendanceCorrection $correction): JsonResponse
    {
        return $this->decide($request, $correction, 'rejected');
    }

    private function decide(Request $request, AttendanceCorrection $correction, string $decision): JsonResponse
    {
        $actor = $request->user();

        if (! UserScope::canReview($actor, $correction->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($correction->employee_id === $actor->id) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($correction->status !== 'pending') {
            return ApiResponse::error('Pengajuan koreksi ini sudah diproses.', 409);
        }

        $note = trim((string) $request->input('review_note', ''));

        if ($decision === 'rejected' && $note === '') {
            return ApiResponse::error('Data tidak valid', 422, [
                'review_note' => ['Alasan penolakan wajib diisi.'],
            ]);
        }

        $correction->update([
            'status' => $decision,
            'reviewed_by' => $actor->id,
            'reviewed_at' => now(),
            'review_note' => $note === '' ? null : $note,
        ]);

        if ($decision === 'approved') {
            $attendance = $correction->attendance;

            if ($attendance !== null) {
                $attendance->update([
                    'check_in_at' => $correction->requested_check_in_at ?? $attendance->check_in_at,
                    'check_out_at' => $correction->requested_check_out_at ?? $attendance->check_out_at,
                    'status' => 'corrected',
                    'notes' => 'Dikoreksi: '.$correction->reason,
                ]);

                AuditLogger::log($actor, 'attendance.correct', 'attendance', $attendance->id);
            }
        }

        Notifier::send(
            $correction->employee_id,
            'attendance',
            $decision === 'approved' ? 'Koreksi absensi disetujui' : 'Koreksi absensi ditolak',
            $decision === 'approved'
                ? 'Koreksi absensi Anda disetujui dan data telah diperbarui.'
                : 'Koreksi absensi ditolak.'.($note === '' ? '' : ' Catatan: '.$note),
            '/attendance',
        );

        AuditLogger::log($actor, 'attendance.correction_'.$decision, 'attendance_correction', $correction->id);

        $correction->load(['employee', 'reviewer', 'attendance.schedule.shift', 'attendance.schedule.employee.department']);

        return ApiResponse::success(
            Presenter::correction($correction),
            $decision === 'approved' ? 'Koreksi disetujui' : 'Koreksi ditolak',
        );
    }
}
