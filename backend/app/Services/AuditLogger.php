<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\Request;

class AuditLogger
{
    public static function log(?User $actor, string $action, string $subjectType, ?int $subjectId, array $meta = []): void
    {
        /** @var Request|null $request */
        $request = app()->bound('request') ? request() : null;

        AuditLog::create([
            'actor_id' => $actor?->id,
            'action' => $action,
            'subject_type' => $subjectType,
            'subject_id' => $subjectId,
            'ip_address' => $request?->ip(),
            'user_agent' => substr((string) $request?->userAgent(), 0, 255),
            'meta' => $meta === [] ? null : $meta,
        ]);
    }
}
