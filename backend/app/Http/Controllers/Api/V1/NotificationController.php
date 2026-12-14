<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Notification;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $items = Notification::where('user_id', $request->user()->id)
            ->orderByDesc('created_at')
            ->get();

        $unread = $items->whereNull('read_at')->count();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (Notification $notification) => Presenter::notification($notification),
            defaultPerPage: 20,
            extra: ['unread_count' => $unread],
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    public function read(Request $request, Notification $notification): JsonResponse
    {
        if ($notification->user_id !== $request->user()->id) {
            return ApiResponse::error('Data tidak ditemukan.', 404);
        }

        if ($notification->read_at === null) {
            $notification->update(['read_at' => now()]);
        }

        return ApiResponse::success(null, 'Ditandai sudah dibaca');
    }

    public function readAll(Request $request): JsonResponse
    {
        Notification::where('user_id', $request->user()->id)
            ->whereNull('read_at')
            ->update(['read_at' => now()]);

        return ApiResponse::success(null, 'Semua notifikasi ditandai sudah dibaca');
    }
}
