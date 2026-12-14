<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\LeaveRequest;
use App\Models\LeaveType;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\Notifier;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class LeaveController extends Controller
{
    public function types(): JsonResponse
    {
        $types = LeaveType::orderBy('id')->get()->map(fn (LeaveType $type) => [
            'id' => $type->id,
            'name' => $type->name,
            'requires_attachment' => $type->requires_attachment,
            'is_active' => $type->is_active,
        ]);

        return ApiResponse::success($types);
    }

    public function index(Request $request): JsonResponse
    {
        $actor = $request->user();
        $mine = $request->query('mine') === '1' || $actor->role === 'employee';

        if (! $mine && $actor->role === 'supervisor' && ! $actor->hasPermission('leave.approve')) {
            return ApiResponse::error('Anda tidak memiliki akses ke fitur ini.', 403);
        }

        $query = LeaveRequest::query()->with(['employee', 'leaveType', 'reviewer']);

        if ($mine) {
            $query->where('employee_id', $actor->id);
        } else {
            $query->whereIn('employee_id', UserScope::employeeIds($actor))
                ->where('employee_id', '!=', $actor->id);
        }

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        if ($leaveTypeId = $request->query('leave_type_id')) {
            $query->where('leave_type_id', (int) $leaveTypeId);
        }

        if ($from = $request->query('from')) {
            $query->whereDate('end_date', '>=', $from);
        }

        if ($to = $request->query('to')) {
            $query->whereDate('start_date', '<=', $to);
        }

        $items = $query->orderByDesc('created_at')->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (LeaveRequest $leave) => Presenter::leave($leave),
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    public function show(Request $request, LeaveRequest $leave): JsonResponse
    {
        $actor = $request->user();

        if ($leave->employee_id !== $actor->id && ! UserScope::canReview($actor, $leave->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        $leave->load(['employee', 'leaveType', 'reviewer']);

        return ApiResponse::success(Presenter::leave($leave));
    }

    public function store(Request $request): JsonResponse
    {
        $actor = $request->user();

        $data = $request->validate([
            'leave_type_id' => ['required', 'integer', 'exists:leave_types,id'],
            'start_date' => ['required', 'date_format:Y-m-d'],
            'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date'],
            'reason' => ['required', 'string', 'max:255'],
            'attachment' => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ], [
            'leave_type_id.required' => 'Jenis pengajuan wajib dipilih.',
            'start_date.required' => 'Tanggal mulai wajib diisi.',
            'end_date.required' => 'Tanggal selesai wajib diisi.',
            'end_date.after_or_equal' => 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
            'reason.required' => 'Alasan wajib diisi.',
            'attachment.mimes' => 'Format file tidak didukung. Gunakan JPG, PNG, atau WEBP.',
            'attachment.max' => 'Ukuran file maksimal 5 MB.',
        ]);

        $type = LeaveType::findOrFail($data['leave_type_id']);
        $file = $request->file('attachment');

        if ($type->requires_attachment && $file === null) {
            throw ValidationException::withMessages([
                'attachment' => ['Jenis ini wajib melampirkan dokumen pendukung.'],
            ]);
        }

        $path = $file?->store('leave-attachments', 'public');

        $leave = LeaveRequest::create([
            'employee_id' => $actor->id,
            'leave_type_id' => $type->id,
            'start_date' => $data['start_date'],
            'end_date' => $data['end_date'],
            'reason' => trim($data['reason']),
            'status' => 'pending',
            'attachment_name' => $file?->getClientOriginalName(),
            'attachment_path' => $path,
        ]);

        $approvers = User::where('role', 'hr')->pluck('id');

        if ($actor->supervisor_id !== null
            && $actor->supervisor?->hasPermission('leave.approve')) {
            $approvers = $approvers->push($actor->supervisor_id);
        }

        foreach ($approvers->unique() as $approverId) {
            Notifier::send(
                $approverId,
                'leave',
                'Pengajuan '.$type->name.' baru',
                $actor->name.' mengajukan '.$type->name.'.',
                '/leave/'.$leave->id,
            );
        }

        AuditLogger::log($actor, 'leave.create', 'leave_request', $leave->id);

        $leave->load(['employee', 'leaveType', 'reviewer']);

        return ApiResponse::success(
            Presenter::leave($leave),
            'Pengajuan berhasil dikirim',
            status: 201,
        );
    }

    public function approve(Request $request, LeaveRequest $leave): JsonResponse
    {
        return $this->decide($request, $leave, 'approved');
    }

    public function reject(Request $request, LeaveRequest $leave): JsonResponse
    {
        return $this->decide($request, $leave, 'rejected');
    }

    public function cancel(Request $request, LeaveRequest $leave): JsonResponse
    {
        $actor = $request->user();

        if ($leave->employee_id !== $actor->id) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($leave->status !== 'pending') {
            return ApiResponse::error('Hanya pengajuan Pending yang dapat dibatalkan.', 409);
        }

        $leave->update(['status' => 'cancelled']);

        AuditLogger::log($actor, 'leave.cancel', 'leave_request', $leave->id);

        $leave->load(['employee', 'leaveType', 'reviewer']);

        return ApiResponse::success(Presenter::leave($leave), 'Pengajuan dibatalkan');
    }

    private function decide(Request $request, LeaveRequest $leave, string $decision): JsonResponse
    {
        $actor = $request->user();

        if (! UserScope::canReview($actor, $leave->employee_id)) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($leave->employee_id === $actor->id) {
            return ApiResponse::error('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($leave->status !== 'pending') {
            return ApiResponse::error('Pengajuan ini sudah diproses ('.ucwords($leave->status).').', 409);
        }

        $note = trim((string) $request->input('review_note', ''));

        if ($decision === 'rejected' && $note === '') {
            return ApiResponse::error('Data tidak valid', 422, [
                'review_note' => ['Alasan penolakan wajib diisi.'],
            ]);
        }

        $leave->update([
            'status' => $decision,
            'reviewed_by' => $actor->id,
            'reviewed_at' => now(),
            'review_note' => $note === '' ? null : $note,
        ]);

        Notifier::send(
            $leave->employee_id,
            'leave',
            $decision === 'approved' ? 'Pengajuan disetujui' : 'Pengajuan ditolak',
            'Pengajuan '.$leave->leaveType?->name.' Anda '
                .($decision === 'approved' ? 'disetujui' : 'ditolak').'.',
            '/leave/'.$leave->id,
        );

        AuditLogger::log($actor, 'leave.'.$decision, 'leave_request', $leave->id);

        $leave->load(['employee', 'leaveType', 'reviewer']);

        return ApiResponse::success(
            Presenter::leave($leave),
            $decision === 'approved' ? 'Pengajuan disetujui' : 'Pengajuan ditolak',
        );
    }
}
