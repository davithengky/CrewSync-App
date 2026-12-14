<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\TaskAssignment;
use App\Models\TaskAttachment;
use App\Services\AuditLogger;
use App\Support\ApiResponse;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class TaskAttachmentController extends Controller
{
    public function store(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->ensureOwner($request, $assignment);

        if ($assignment->status !== 'in_progress') {
            return ApiResponse::error('Bukti hanya dapat diunggah saat tugas berstatus In Progress.', 422);
        }

        $data = $request->validate([
            'file' => ['required', 'file', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ], [
            'file.required' => 'File bukti wajib dipilih.',
            'file.mimes' => 'Format file tidak didukung. Gunakan JPG, PNG, atau WEBP.',
            'file.max' => 'Ukuran file maksimal 5 MB.',
        ]);

        $file = $data['file'];
        $path = $file->store('task-attachments', 'public');

        $attachment = TaskAttachment::create([
            'task_assignment_id' => $assignment->id,
            'uploaded_by' => $actor->id,
            'original_name' => $file->getClientOriginalName(),
            'file_path' => $path,
            'disk' => 'public',
            'mime_type' => $file->getMimeType() ?? 'application/octet-stream',
            'file_size' => $file->getSize() ?? 0,
        ]);

        return ApiResponse::success(
            Presenter::attachment($attachment),
            'Bukti berhasil diunggah',
            status: 201,
        );
    }

    public function show(Request $request, TaskAttachment $attachment): JsonResponse
    {
        $actor = $request->user();
        $assignment = $attachment->assignment;

        if ($assignment === null) {
            return ApiResponse::error('Penugasan tidak ditemukan.', 404);
        }

        $mine = $assignment->employee_id === $actor->id;
        $canReview = $actor->role === 'owner'
            || ($actor->role === 'supervisor' && UserScope::has($actor, $assignment->employee_id));

        if (! $mine && ! $canReview) {
            throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
        }

        $bytes = '';

        if ($attachment->file_path !== null && Storage::disk($attachment->disk ?: 'public')->exists($attachment->file_path)) {
            $bytes = base64_encode(Storage::disk($attachment->disk ?: 'public')->get($attachment->file_path));
        }

        return ApiResponse::success(['bytes' => $bytes], 'File attachment');
    }

    public function destroy(Request $request, TaskAttachment $attachment): JsonResponse
    {
        $actor = $request->user();
        $assignment = $attachment->assignment;

        if ($assignment === null) {
            return ApiResponse::error('Penugasan tidak ditemukan.', 404);
        }

        if ($assignment->employee_id !== $actor->id) {
            throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($assignment->status !== 'in_progress') {
            return ApiResponse::error('Bukti hanya dapat dihapus saat tugas berstatus In Progress.', 422);
        }

        if ($attachment->file_path !== null) {
            Storage::disk($attachment->disk ?: 'public')->delete($attachment->file_path);
        }

        $attachment->delete();

        AuditLogger::log($actor, 'task.attachment_delete', 'task_attachment', $attachment->id);

        return ApiResponse::success(null, 'Bukti dihapus');
    }

    private function ensureOwner(Request $request, TaskAssignment $assignment): void
    {
        if ($assignment->employee_id !== $request->user()->id) {
            throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
        }
    }
}
