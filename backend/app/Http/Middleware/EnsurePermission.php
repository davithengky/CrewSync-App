<?php

namespace App\Http\Middleware;

use App\Support\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsurePermission
{
    public function handle(Request $request, Closure $next, string $permission): Response
    {
        $user = $request->user();

        if ($user === null) {
            return ApiResponse::error('Sesi Anda berakhir. Silakan login kembali.', 401);
        }

        if (! $user->hasPermission($permission)) {
            return ApiResponse::error('Anda tidak memiliki akses ke fitur ini.', 403);
        }

        return $next($request);
    }
}
