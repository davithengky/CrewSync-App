<?php

namespace App\Support;

use App\Models\Attendance;
use App\Models\AttendanceCorrection;
use App\Models\AuditLog;
use App\Models\LeaveRequest;
use App\Models\Notification;
use App\Models\PerformanceCriteria;
use App\Models\PerformanceReview;
use App\Models\Schedule;
use App\Models\Task;
use App\Models\TaskAssignment;
use App\Models\TaskAttachment;
use App\Models\TaskComment;
use App\Models\User;
use App\Models\WorkLocation;
use Carbon\CarbonInterface;

/**
 * Bentuk JSON disamakan dengan kontrak mock yang dipakai frontend Flutter.
 */
class Presenter
{
    public static function date(?CarbonInterface $date): ?string
    {
        return $date?->toIso8601String();
    }

    public static function day(?CarbonInterface $date): ?string
    {
        return $date?->format('Y-m-d');
    }

    public static function ref($model): ?array
    {
        return $model === null ? null : ['id' => $model->id, 'name' => $model->name];
    }

    public static function employeeRef(?User $user): ?array
    {
        return $user === null ? null : [
            'id' => $user->id,
            'name' => $user->name,
            'employee_code' => $user->employee_code,
        ];
    }

    public static function location(?WorkLocation $location): array
    {
        return $location === null ? [] : [
            'id' => $location->id,
            'name' => $location->name,
            'address' => $location->address,
            'latitude' => $location->latitude,
            'longitude' => $location->longitude,
            'attendance_radius_m' => $location->attendance_radius_m,
            'is_active' => $location->is_active,
        ];
    }

    public static function user(User $user, bool $withPermissions = true): array
    {
        return [
            'id' => $user->id,
            'user_id' => $user->id,
            'employee_id' => $user->id,
            'employee_code' => $user->employee_code,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'role' => $user->role,
            'is_active' => $user->is_active,
            'employment_status' => $user->is_active ? 'active' : 'inactive',
            'join_date' => self::day($user->join_date),
            'department' => self::ref($user->department),
            'position' => self::ref($user->position),
            'work_location' => self::ref($user->workLocation),
            'supervisor' => self::ref($user->supervisor),
            'permissions' => $withPermissions ? $user->permissionNames() : [],
        ];
    }

    public static function attendanceBrief(Attendance $attendance): array
    {
        return [
            'id' => $attendance->id,
            'schedule_id' => $attendance->schedule_id,
            'status' => $attendance->effectiveStatus(),
            'check_in_at' => self::date($attendance->check_in_at),
            'check_out_at' => self::date($attendance->check_out_at),
            'check_in_distance_m' => $attendance->check_in_distance_m,
            'check_in_accuracy_m' => $attendance->check_in_accuracy_m,
            'check_out_accuracy_m' => $attendance->check_out_accuracy_m,
            'notes' => $attendance->notes,
        ];
    }

    public static function schedule(Schedule $schedule, bool $detail = false, bool $withAttendance = true): array
    {
        $shift = $schedule->shift;

        return [
            'id' => $schedule->id,
            'employee' => self::employeeRef($schedule->employee),
            'shift' => $shift === null ? null : [
                'id' => $shift->id,
                'name' => $shift->name,
                'grace_period_minutes' => $shift->grace_period_minutes,
            ],
            'work_location' => self::location($schedule->workLocation),
            'work_date' => self::day($schedule->work_date),
            'start_at' => self::date($schedule->start_at),
            'end_at' => self::date($schedule->end_at),
            'status' => $schedule->status,
            'published_at' => self::date($schedule->published_at),
            'created_by' => self::ref($schedule->creator),
            'notes' => $schedule->notes,
            'attendance' => $withAttendance && $schedule->attendance !== null
                ? self::attendanceBrief($schedule->attendance)
                : null,
            ...($detail ? [
                'history' => $schedule->histories
                    ->sortByDesc('created_at')
                    ->values()
                    ->map(fn ($history) => [
                        'action' => $history->action,
                        'changed_by' => self::ref($history->user),
                        'reason' => $history->reason,
                        'created_at' => self::date($history->created_at),
                    ])->all(),
            ] : []),
        ];
    }

    /**
     * Baris absensi harian: jadwal + attendance (boleh null) + status turunan.
     */
    public static function attendanceRow(Schedule $schedule): array
    {
        $attendance = $schedule->attendance;
        $shift = $schedule->shift;

        if ($attendance !== null) {
            $status = $attendance->effectiveStatus();
        } else {
            $grace = $shift?->grace_period_minutes ?? 0;
            $status = now()->greaterThan($schedule->start_at->copy()->addMinutes($grace))
                ? 'absent'
                : 'not_started';
        }

        return [
            'id' => $attendance?->id,
            'schedule_id' => $schedule->id,
            'employee' => self::employeeRef($schedule->employee),
            'department' => self::ref($schedule->employee?->department),
            'schedule' => self::schedule($schedule, withAttendance: false),
            'check_in_at' => self::date($attendance?->check_in_at),
            'check_out_at' => self::date($attendance?->check_out_at),
            'status' => $status,
            'check_in_distance_m' => $attendance?->check_in_distance_m,
            'check_in_accuracy_m' => $attendance?->check_in_accuracy_m,
            'check_out_accuracy_m' => $attendance?->check_out_accuracy_m,
            'notes' => $attendance?->notes,
        ];
    }

    public static function correction(AttendanceCorrection $correction, bool $withAttendance = true): array
    {
        $attendance = $correction->attendance;

        return [
            'id' => $correction->id,
            'attendance_id' => $correction->attendance_id,
            'employee' => self::employeeRef($correction->employee),
            'reason' => $correction->reason,
            'status' => $correction->status,
            'fix_check_in' => $correction->fix_check_in,
            'fix_check_out' => $correction->fix_check_out,
            'requested_check_in_at' => self::date($correction->requested_check_in_at),
            'requested_check_out_at' => self::date($correction->requested_check_out_at),
            'reviewer' => $correction->reviewer?->name,
            'reviewed_at' => self::date($correction->reviewed_at),
            'review_note' => $correction->review_note,
            'created_at' => self::date($correction->created_at),
            'attendance' => $withAttendance && $attendance?->schedule !== null
                ? self::attendanceRow($attendance->schedule)
                : null,
        ];
    }

    public static function attachment(TaskAttachment $attachment): array
    {
        return [
            'id' => $attachment->id,
            'original_name' => $attachment->original_name,
            'mime_type' => $attachment->mime_type,
            'file_size' => $attachment->file_size,
        ];
    }

    public static function assignment(TaskAssignment $assignment): array
    {
        return [
            'id' => $assignment->id,
            'task_id' => $assignment->task_id,
            'employee' => self::employeeRef($assignment->employee),
            'status' => $assignment->status,
            'started_at' => self::date($assignment->started_at),
            'submitted_at' => self::date($assignment->submitted_at),
            'reviewed_at' => self::date($assignment->reviewed_at),
            'reviewer' => $assignment->reviewer?->name,
            'review_note' => $assignment->review_note,
            'submission_note' => $assignment->submission_note,
            'attachments' => $assignment->attachments->map(fn ($a) => self::attachment($a))->all(),
            'comments_count' => $assignment->comments->count(),
        ];
    }

    public static function task(Task $task): array
    {
        return [
            'id' => $task->id,
            'title' => $task->title,
            'description' => $task->description,
            'priority' => $task->priority,
            'due_at' => self::date($task->due_at),
            'created_at' => self::date($task->created_at),
            'work_location' => self::ref($task->workLocation),
            'created_by' => self::ref($task->creator),
            'status' => $task->aggregatedStatus(),
            'assignments' => $task->assignments->map(fn ($a) => self::assignment($a))->all(),
        ];
    }

    public static function comment(TaskComment $comment): array
    {
        return [
            'id' => $comment->id,
            'user' => self::ref($comment->user),
            'body' => $comment->body,
            'created_at' => self::date($comment->created_at),
        ];
    }

    public static function leave(LeaveRequest $leave): array
    {
        return [
            'id' => $leave->id,
            'employee' => self::employeeRef($leave->employee),
            'leave_type' => self::ref($leave->leaveType),
            'start_date' => self::day($leave->start_date),
            'end_date' => self::day($leave->end_date),
            'days' => $leave->days,
            'reason' => $leave->reason,
            'status' => $leave->status,
            'attachment_name' => $leave->attachment_name,
            'reviewer' => $leave->reviewer?->name,
            'reviewed_at' => self::date($leave->reviewed_at),
            'review_note' => $leave->review_note,
            'created_at' => self::date($leave->created_at),
        ];
    }

    public static function notification(Notification $notification): array
    {
        return [
            'id' => $notification->id,
            'type' => $notification->type,
            'title' => $notification->title,
            'body' => $notification->body,
            'data' => ['route' => $notification->data['route'] ?? null],
            'read_at' => self::date($notification->read_at),
            'created_at' => self::date($notification->created_at),
        ];
    }

    public static function criteria(PerformanceCriteria $criteria): array
    {
        return [
            'id' => $criteria->id,
            'name' => $criteria->name,
            'weight' => $criteria->weight,
        ];
    }

    public static function review(PerformanceReview $review): array
    {
        return [
            'id' => $review->id,
            'employee' => self::employeeRef($review->employee),
            'reviewer' => self::ref($review->reviewer),
            'period_start' => self::day($review->period_start),
            'period_end' => self::day($review->period_end),
            'total_score' => $review->total_score,
            'comments' => $review->comments,
            'status' => $review->status,
            'items' => $review->items->map(fn ($item) => [
                'criteria_id' => $item->criteria_id,
                'name' => $item->criteria->name,
                'weight' => $item->criteria->weight,
                'score' => $item->score,
            ])->all(),
        ];
    }

    public static function audit(AuditLog $log): array
    {
        return [
            'id' => $log->id,
            'actor' => self::ref($log->actor),
            'action' => $log->action,
            'subject_type' => $log->subject_type,
            'subject_id' => $log->subject_id,
            'ip_address' => $log->ip_address,
            'created_at' => self::date($log->created_at),
        ];
    }
}
