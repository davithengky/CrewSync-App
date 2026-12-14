<?php

use App\Http\Controllers\Api\V1\AttendanceController;
use App\Http\Controllers\Api\V1\AttendanceCorrectionController;
use App\Http\Controllers\Api\V1\AuditLogController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\EmployeeController;
use App\Http\Controllers\Api\V1\LeaveController;
use App\Http\Controllers\Api\V1\MasterDataController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PerformanceController;
use App\Http\Controllers\Api\V1\ProfileController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\ScheduleController;
use App\Http\Controllers\Api\V1\TaskAssignmentController;
use App\Http\Controllers\Api\V1\TaskAttachmentController;
use App\Http\Controllers\Api\V1\TaskController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| CrewSync REST API — /api/v1
|--------------------------------------------------------------------------
| Seluruh endpoint mengembalikan JSON dengan envelope:
|   { success, message, data, meta }
| Autentikasi memakai Bearer token (Laravel Sanctum), bukan session/CSRF.
*/

Route::prefix('v1')->group(function () {
    // ---------------- Publik ----------------
    Route::post('auth/login', [AuthController::class, 'login']);
    Route::post('auth/forgot-password', [AuthController::class, 'forgotPassword']);
    Route::post('auth/reset-password', [AuthController::class, 'resetPassword']);

    Route::middleware('auth:sanctum')->group(function () {
        // ---------------- Akun ----------------
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('auth/me', [AuthController::class, 'me']);

        Route::put('profile', [ProfileController::class, 'update']);
        Route::put('profile/password', [ProfileController::class, 'password']);

        // ---------------- Karyawan ----------------
        Route::get('employees', [EmployeeController::class, 'index'])->middleware('role:owner,hr,supervisor');
        Route::post('employees', [EmployeeController::class, 'store'])->middleware('role:owner,hr');
        Route::get('employees/{employee}', [EmployeeController::class, 'show']);
        Route::put('employees/{employee}', [EmployeeController::class, 'update'])->middleware('role:owner,hr');
        Route::post('employees/{employee}/deactivate', [EmployeeController::class, 'deactivate'])->middleware('role:owner,hr');

        // ---------------- Data master ----------------
        foreach (['departments', 'positions', 'work-locations', 'shifts'] as $kind) {
            Route::get($kind, [MasterDataController::class, 'index'])->defaults('kind', $kind);
            Route::post($kind, [MasterDataController::class, 'store'])->defaults('kind', $kind)->middleware('role:owner,hr');
            Route::put($kind.'/{id}', [MasterDataController::class, 'update'])->defaults('kind', $kind)->middleware('role:owner,hr');
            Route::delete($kind.'/{id}', [MasterDataController::class, 'destroy'])->defaults('kind', $kind)->middleware('role:owner,hr');
        }

        // ---------------- Jadwal ----------------
        Route::get('schedules', [ScheduleController::class, 'index'])->middleware('role:owner,hr');
        Route::post('schedules', [ScheduleController::class, 'store'])->middleware('role:owner,hr');
        Route::get('team/schedules', [ScheduleController::class, 'team'])->middleware('role:owner,hr,supervisor');
        Route::get('my/schedules', [ScheduleController::class, 'mine']);
        Route::get('schedules/{schedule}', [ScheduleController::class, 'show']);
        Route::put('schedules/{schedule}', [ScheduleController::class, 'update'])->middleware('role:owner,hr');
        Route::post('schedules/{schedule}/publish', [ScheduleController::class, 'publish'])->middleware('role:owner,hr');
        Route::post('schedules/{schedule}/cancel', [ScheduleController::class, 'cancel'])->middleware('role:owner,hr');
        Route::delete('schedules/{schedule}', [ScheduleController::class, 'destroy'])->middleware('role:owner,hr');

        // ---------------- Absensi ----------------
        Route::post('attendance/check-in', [AttendanceController::class, 'checkIn']);
        Route::post('attendance/check-out', [AttendanceController::class, 'checkOut']);
        Route::get('attendance/me', [AttendanceController::class, 'mine']);
        Route::get('attendance', [AttendanceController::class, 'index'])->middleware('role:owner,hr,supervisor');
        Route::get('attendance/{attendance}', [AttendanceController::class, 'show']);
        Route::post('attendance/{attendance}/corrections', [AttendanceCorrectionController::class, 'store']);

        // ---------------- Koreksi absensi ----------------
        Route::get('attendance-corrections', [AttendanceCorrectionController::class, 'index']);
        Route::get('attendance-corrections/{correction}', [AttendanceCorrectionController::class, 'show']);
        Route::post('attendance-corrections/{correction}/approve', [AttendanceCorrectionController::class, 'approve']);
        Route::post('attendance-corrections/{correction}/reject', [AttendanceCorrectionController::class, 'reject']);

        // ---------------- Tugas ----------------
        Route::get('tasks', [TaskController::class, 'index']);
        Route::get('my/tasks', [TaskController::class, 'mine']);
        Route::get('tasks/{task}', [TaskController::class, 'show']);
        Route::post('tasks', [TaskController::class, 'store'])->middleware('role:owner,supervisor');
        Route::put('tasks/{task}', [TaskController::class, 'update'])->middleware('role:owner,supervisor');
        Route::post('tasks/{task}/assignments', [TaskController::class, 'assign'])->middleware('role:owner,supervisor');

        Route::post('task-assignments/{assignment}/start', [TaskAssignmentController::class, 'start']);
        Route::post('task-assignments/{assignment}/submit', [TaskAssignmentController::class, 'submit']);
        Route::post('task-assignments/{assignment}/approve', [TaskAssignmentController::class, 'approve']);
        Route::post('task-assignments/{assignment}/request-revision', [TaskAssignmentController::class, 'requestRevision']);
        Route::get('task-assignments/{assignment}/comments', [TaskAssignmentController::class, 'comments']);
        Route::post('task-assignments/{assignment}/comments', [TaskAssignmentController::class, 'addComment']);
        Route::post('task-assignments/{assignment}/attachments', [TaskAttachmentController::class, 'store']);

        Route::get('task-attachments/{attachment}', [TaskAttachmentController::class, 'show']);
        Route::delete('task-attachments/{attachment}', [TaskAttachmentController::class, 'destroy']);

        // ---------------- Cuti ----------------
        Route::get('leave-types', [LeaveController::class, 'types']);
        Route::get('leave-requests', [LeaveController::class, 'index']);
        Route::post('leave-requests', [LeaveController::class, 'store']);
        Route::get('leave-requests/{leave}', [LeaveController::class, 'show']);
        Route::post('leave-requests/{leave}/approve', [LeaveController::class, 'approve']);
        Route::post('leave-requests/{leave}/reject', [LeaveController::class, 'reject']);
        Route::post('leave-requests/{leave}/cancel', [LeaveController::class, 'cancel']);

        // ---------------- Notifikasi ----------------
        Route::get('notifications', [NotificationController::class, 'index']);
        Route::post('notifications/read-all', [NotificationController::class, 'readAll']);
        Route::post('notifications/{notification}/read', [NotificationController::class, 'read']);

        // ---------------- Dashboard ----------------
        Route::get('dashboard/{role}', [DashboardController::class, 'show'])
            ->whereIn('role', ['owner', 'hr', 'supervisor', 'employee']);

        // ---------------- Kinerja ----------------
        Route::get('performance/criteria', [PerformanceController::class, 'criteria']);
        Route::get('performance/reviews', [PerformanceController::class, 'index']);
        Route::post('performance/reviews', [PerformanceController::class, 'store'])
            ->middleware('role:owner,hr,supervisor');

        // ---------------- Laporan & audit ----------------
        Route::get('reports/{type}', [ReportController::class, 'show'])
            ->whereIn('type', ['attendance', 'schedules', 'tasks', 'leave', 'performance'])
            ->middleware('role:owner,hr,supervisor');

        Route::get('audit-logs', [AuditLogController::class, 'index'])->middleware('role:owner,hr');
    });
});
