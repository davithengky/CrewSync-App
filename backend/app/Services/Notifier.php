<?php

namespace App\Services;

use App\Models\Notification;

class Notifier
{
    public static function send(int $userId, string $type, string $title, string $body, string $route): void
    {
        Notification::create([
            'user_id' => $userId,
            'type' => $type,
            'title' => $title,
            'body' => $body,
            'data' => ['route' => $route],
        ]);
    }
}
