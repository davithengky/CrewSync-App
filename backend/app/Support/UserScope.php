<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Support\Collection;

/**
 * Menentukan cakupan data (scope) berdasarkan peran pengguna.
 *
 * owner / hr  : seluruh karyawan
 * supervisor  : bawahan langsung (users.supervisor_id)
 * employee    : dirinya sendiri
 *
 * Perilaku ini sengaja disamakan dengan mock frontend: supervisor tidak
 * melihat dirinya sendiri pada daftar tim.
 */
class UserScope
{
    public static function employeeIds(User $user): Collection
    {
        if (in_array($user->role, ['owner', 'hr'], true)) {
            return User::query()->pluck('id');
        }

        if ($user->role === 'supervisor') {
            return self::subordinates($user);
        }

        return collect([$user->id]);
    }

    public static function subordinates(User $user): Collection
    {
        return User::query()->where('supervisor_id', $user->id)->pluck('id');
    }

    public static function has(User $user, ?int $employeeId): bool
    {
        if ($employeeId === null) {
            return false;
        }

        return self::employeeIds($user)->contains($employeeId);
    }

    /**
     * Boleh meninjau pengajuan (cuti / koreksi absensi) milik karyawan lain.
     * Peninjau tidak boleh menyetujui pengajuannya sendiri (dicek di controller).
     */
    public static function canReview(User $user, int $employeeId): bool
    {
        if (in_array($user->role, ['owner', 'hr'], true)) {
            return true;
        }

        return $user->role === 'supervisor'
            && $user->hasPermission('leave.approve')
            && self::has($user, $employeeId);
    }

    public static function canApprove(User $user): bool
    {
        return in_array($user->role, ['owner', 'hr'], true)
            || ($user->role === 'supervisor' && $user->hasPermission('leave.approve'));
    }

    public static function isAdmin(User $user): bool
    {
        return in_array($user->role, ['owner', 'hr'], true);
    }
}
