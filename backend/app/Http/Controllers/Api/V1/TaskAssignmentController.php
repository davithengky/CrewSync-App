<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\TaskAssignment;
use App\Models\TaskComment;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\Notifier;
use App\Support\ApiResponse;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class TaskAssignmentController extends Controller
{
    public function start(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->authorize($request, $assignment, mine: true);

        if (! in_array($assignment->status, ['todo', 'revision_requested'], true)) {
            return $this->badTransition($assignment->status, 'in_progress');
        }

        $assignment->update([
            'status' => 'in_progress',
            'started_at' => $assignment->started_at ?? now(),
        ]);

        AuditLogger::log($actor, 'task.start', 'task_assignment', $assignment->id);

        return ApiResponse::success(Presenter::assignment($this->reload($assignment)), 'Tugas dimulai');
    }

    public function submit(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->authorize($request, $assignment, mine: true);

        if ($assignment->status !== 'in_progress') {
            return $this->badTransition($assignment->status, 'submitted');
        }

        if (! $assignment->attachments()->exists()) {
            throw ValidationException::withMessages([
                'attachments' => ['Unggah minimal satu bukti penyelesaian sebelum mengirim tugas.'],
            ]);
        }

        $note = trim((string) $request->input('note', ''));

        $assignment->update([
            'status' => 'submitted',
            'submitted_at' => now(),
            'submission_note' => $note === '' ? null : $note,
        ]);

        $task = $assignment->task;

        if ($task !== null && $task->created_by !== null) {
            Notifier::send(
                $task->created_by,
                'task',
                'Tugas menunggu review',
                $actor->name.' mengirim "'.$task->title.'".',
                '/tasks/'.$task->id,
            );
        }

        AuditLogger::log($actor, 'task.submit', 'task_assignment', $assignment->id);

        return ApiResponse::success(Presenter::assignment($this->reload($assignment)), 'Tugas berhasil dikirim');
    }

    public function approve(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->authorize($request, $assignment, review: true);

        if ($assignment->status !== 'submitted') {
            return $this->badTransition($assignment->status, 'approved');
        }

        $note = trim((string) $request->input('note', ''));

        $assignment->update([
            'status' => 'approved',
            'reviewed_by' => $actor->id,
            'reviewed_at' => now(),
            'review_note' => $note === '' ? null : $note,
        ]);

        $task = $assignment->task;

        if ($task !== null) {
            Notifier::send(
                $assignment->employee_id,
                'task',
                'Tugas disetujui',
                '"'.$task->title.'" telah disetujui.',
                '/tasks/'.$task->id,
            );
        }

        AuditLogger::log($actor, 'task.approve', 'task_assignment', $assignment->id);

        return ApiResponse::success(Presenter::assignment($this->reload($assignment)), 'Tugas disetujui');
    }

    public function requestRevision(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->authorize($request, $assignment, review: true);

        if ($assignment->status !== 'submitted') {
            return $this->badTransition($assignment->status, 'revision_requested');
        }

        $note = trim((string) $request->input('note', ''));

        if ($note === '') {
            throw ValidationException::withMessages([
                'note' => ['Catatan revisi wajib diisi.'],
            ]);
        }

        $assignment->update([
            'status' => 'revision_requested',
            'reviewed_by' => $actor->id,
            'reviewed_at' => now(),
            'review_note' => $note,
        ]);

        $task = $assignment->task;

        if ($task !== null) {
            Notifier::send(
                $assignment->employee_id,
                'task',
                'Revisi diminta',
                '"'.$task->title.'": '.$note,
                '/tasks/'.$task->id,
            );
        }

        AuditLogger::log($actor, 'task.request_revision', 'task_assignment', $assignment->id);

        return ApiResponse::success(
            Presenter::assignment($this->reload($assignment)),
            'Permintaan revisi dikirim',
        );
    }

    public function comments(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $this->authorize($request, $assignment, mine: $request->user()->role === 'employee');

        $comments = $assignment->comments()->with('user')->orderBy('created_at')->get();

        return ApiResponse::success(
            $comments->map(fn (TaskComment $comment) => Presenter::comment($comment))->all(),
        );
    }

    public function addComment(Request $request, TaskAssignment $assignment): JsonResponse
    {
        $actor = $request->user();
        $this->authorize($request, $assignment, mine: $actor->role === 'employee');

        $data = $request->validate([
            'body' => ['required', 'string'],
        ], [
            'body.required' => 'Komentar tidak boleh kosong.',
        ]);

        $comment = TaskComment::create([
            'task_assignment_id' => $assignment->id,
            'user_id' => $actor->id,
            'body' => trim($data['body']),
        ]);

        $task = $assignment->task;

        if ($task !== null) {
            $target = $actor->id === $assignment->employee_id
                ? $task->created_by
                : $assignment->employee_id;

            if ($target !== null) {
                Notifier::send(
                    $target,
                    'task',
                    'Komentar baru',
                    $actor->name.' berkomentar pada "'.$task->title.'".',
                    '/tasks/'.$task->id,
                );
            }
        }

        $comment->load('user');

        return ApiResponse::success(Presenter::comment($comment), status: 201);
    }

    private function authorize(
        Request $request,
        TaskAssignment $assignment,
        bool $mine = false,
        bool $review = false,
    ): void {
        $actor = $request->user();

        $assignment->loadMissing(['task', 'employee', 'reviewer', 'attachments', 'comments']);

        if ($mine && $assignment->employee_id !== $actor->id) {
            throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
        }

        if ($review) {
            $allowed = $actor->role === 'owner'
                || ($actor->role === 'supervisor' && UserScope::has($actor, $assignment->employee_id));

            if (! $allowed) {
                throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
            }

            return;
        }

        if ($mine) {
            return;
        }

        $allowed = in_array($actor->role, ['owner', 'hr'], true)
            || UserScope::has($actor, $assignment->employee_id);

        if (! $allowed) {
            throw new ApiException('Anda tidak berhak mengakses data ini.', 403);
        }
    }

    private function badTransition(string $from, string $to): JsonResponse
    {
        return ApiResponse::error(
            'Transisi status tidak valid: '.$this->label($from).' → '.$this->label($to).'.',
            422,
            code: 'invalid_transition',
        );
    }

    private function label(string $status): string
    {
        return ucwords(str_replace('_', ' ', $status));
    }

    private function reload(TaskAssignment $assignment): TaskAssignment
    {
        return $assignment->fresh(['task', 'employee', 'reviewer', 'attachments', 'comments']);
    }
}
