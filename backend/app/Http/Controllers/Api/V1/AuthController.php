<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\PasswordResetToken;
use App\Models\User;
use App\Services\AuditLogger;
use App\Support\ApiResponse;
use App\Support\Presenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ], [
            'email.required' => 'Email wajib diisi.',
            'email.email' => 'Format email tidak valid.',
            'password.required' => 'Password wajib diisi.',
        ]);

        $user = User::with(['department', 'position', 'workLocation'])
            ->where('email', strtolower(trim($data['email'])))
            ->first();

        if ($user === null || ! Hash::check($data['password'], $user->password)) {
            return ApiResponse::error('Email atau password salah.', 401);
        }

        if (! $user->is_active) {
            return ApiResponse::error(
                'Akun Anda dinonaktifkan. Hubungi HR atau Owner.',
                403,
            );
        }

        // Satu token aktif per perangkat; token lama dibiarkan agar sesi lain tetap jalan.
        $token = $user->createToken('mobile-app')->plainTextToken;

        AuditLogger::log($user, 'auth.login', 'user', $user->id);

        return ApiResponse::success([
            'token' => $token,
            'user' => Presenter::user($user),
        ], 'Login berhasil');
    }

    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user !== null) {
            $token = $user->currentAccessToken();

            if ($token !== null && method_exists($token, 'delete')) {
                $token->delete();
            }
        }

        return ApiResponse::success(null, 'Logout berhasil');
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load(['department', 'position', 'workLocation']);

        return ApiResponse::success(Presenter::user($user));
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
        ]);

        $user = User::where('email', strtolower(trim($data['email'])))->first();

        if ($user !== null) {
            $token = bin2hex(random_bytes(24));

            PasswordResetToken::updateOrCreate(
                ['email' => $user->email],
                ['token' => Hash::make($token), 'created_at' => now()],
            );
        }

        return ApiResponse::success(
            null,
            'Jika email terdaftar, tautan reset password telah dikirim.',
        );
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'token' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $record = PasswordResetToken::where('email', strtolower(trim($data['email'])))->first();

        if ($record === null || ! Hash::check($data['token'], $record->token)) {
            return ApiResponse::error('Tautan reset password tidak valid atau sudah kedaluwarsa.', 422);
        }

        $user = User::where('email', $record->email)->first();

        if ($user !== null) {
            $user->forceFill(['password' => $data['password']])->save();
            $user->tokens()->delete();
        }

        $record->delete();

        return ApiResponse::success(null, 'Password berhasil diatur ulang.');
    }
}
