<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        if ($user === null) {
            return \App\Support\ApiResponse::error('Sesi Anda berakhir. Silakan login kembali.', 401);
        }

        if ($roles !== [] && ! in_array($user->role, $roles, true)) {
            return \App\Support\ApiResponse::error('Anda tidak memiliki akses ke fitur ini.', 403);
        }

        return $next($request);
    }
}
