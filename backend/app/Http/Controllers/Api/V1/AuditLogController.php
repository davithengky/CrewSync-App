<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuditLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $items = AuditLog::with('actor')->orderByDesc('created_at')->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (AuditLog $log) => Presenter::audit($log),
            defaultPerPage: 20,
        );

        return ApiResponse::success($rows, meta: $meta);
    }
}
