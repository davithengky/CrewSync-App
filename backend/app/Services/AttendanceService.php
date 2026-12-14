<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\Attendance;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Support\Facades\Validator;

class AttendanceService
{
    public function checkIn(User $user, array $data): Attendance
    {
        $schedule = $this->resolveSchedule($user, $data);
        $now = now();
        $start = $schedule->start_at;
        $end = $schedule->end_at;

        $existing = Attendance::where('schedule_id', $schedule->id)->first();

        if ($existing?->check_in_at !== null) {
            throw new ApiException(
                'Anda sudah check-in pukul '.$existing->check_in_at->format('H:i').'.',
                409,
                errorCode: 'already_checked_in',
            );
        }

        $openAt = $start->copy()->subMinutes(60);
        if ($now->lessThan($openAt)) {
            throw new ApiException(
                'Check-in baru dibuka pukul '.$openAt->format('H:i').'.',
                422,
                errorCode: 'too_early',
            );
        }

        if ($now->greaterThan($end)) {
            throw new ApiException(
                'Jadwal ini sudah berakhir.',
                422,
                errorCode: 'schedule_ended',
            );
        }

        [$lat, $lng, $accuracy] = $this->coordinates($data);
        $location = $schedule->workLocation;
        $distance = Geofence::distance($lat, $lng, $location->latitude, $location->longitude);

        if ($distance > $location->attendance_radius_m) {
            throw new ApiException(
                sprintf(
                    'Anda berada %d m dari %s (maksimal %d m). Dekati lokasi kerja lalu coba lagi.',
                    round($distance),
                    $location->name,
                    $location->attendance_radius_m,
                ),
                422,
                errorCode: 'outside_geofence',
            );
        }

        $grace = $schedule->shift?->grace_period_minutes ?? 0;
        $late = $now->greaterThan($start->copy()->addMinutes($grace));

        $record = Attendance::create([
            'schedule_id' => $schedule->id,
            'employee_id' => $user->id,
            'check_in_at' => $now,
            'check_in_lat' => $lat,
            'check_in_lng' => $lng,
            'check_in_distance_m' => round($distance, 1),
            'check_in_accuracy_m' => round($accuracy, 1),
            'status' => $late ? 'late' : 'present',
        ]);

        AuditLogger::log($user, 'attendance.check_in', 'schedule', $schedule->id);

        return $record;
    }

    public function checkOut(User $user, array $data): Attendance
    {
        $schedule = $this->resolveSchedule($user, $data);
        $attendance = Attendance::where('schedule_id', $schedule->id)->first();

        if ($attendance === null || $attendance->check_in_at === null) {
            throw new ApiException(
                'Anda belum check-in pada jadwal ini.',
                422,
                errorCode: 'not_checked_in',
            );
        }

        if ($attendance->check_out_at !== null) {
            throw new ApiException(
                'Anda sudah check-out pukul '.$attendance->check_out_at->format('H:i').'.',
                409,
                errorCode: 'already_checked_out',
            );
        }

        [$lat, $lng, $accuracy] = $this->coordinates($data);
        $location = $schedule->workLocation;
        $distance = Geofence::distance($lat, $lng, $location->latitude, $location->longitude);

        if ($distance > $location->attendance_radius_m) {
            throw new ApiException(
                sprintf(
                    'Anda berada %d m dari %s (maksimal %d m). Dekati lokasi kerja lalu coba lagi.',
                    round($distance),
                    $location->name,
                    $location->attendance_radius_m,
                ),
                422,
                errorCode: 'outside_geofence',
            );
        }

        $attendance->update([
            'check_out_at' => now(),
            'check_out_lat' => $lat,
            'check_out_lng' => $lng,
            'check_out_accuracy_m' => round($accuracy, 1),
        ]);

        AuditLogger::log($user, 'attendance.check_out', 'schedule', $schedule->id);

        return $attendance->fresh();
    }

    private function resolveSchedule(User $user, array $data): Schedule
    {
        $validator = Validator::make($data, [
            'schedule_id' => ['required', 'integer'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'accuracy_m' => ['nullable', 'numeric', 'min:0'],
        ], [
            'schedule_id.required' => 'Jadwal wajib dipilih.',
            'latitude.required' => 'Koordinat lokasi tidak valid.',
            'latitude.numeric' => 'Koordinat lokasi tidak valid.',
            'latitude.between' => 'Koordinat lokasi tidak valid.',
            'longitude.required' => 'Koordinat lokasi tidak valid.',
            'longitude.numeric' => 'Koordinat lokasi tidak valid.',
            'longitude.between' => 'Koordinat lokasi tidak valid.',
        ]);

        $validator->validate();

        $schedule = Schedule::with(['shift', 'workLocation'])
            ->where('id', $data['schedule_id'])
            ->where('employee_id', $user->id)
            ->first();

        if ($schedule === null) {
            throw new ApiException('Jadwal tidak ditemukan.', 404);
        }

        if ($schedule->status !== 'published') {
            throw new ApiException(
                'Jadwal ini belum dipublikasikan atau sudah tidak aktif.',
                422,
                errorCode: 'no_active_schedule',
            );
        }

        return $schedule;
    }

    /**
     * @return array{0: float, 1: float, 2: float}
     */
    private function coordinates(array $data): array
    {
        $lat = (float) $data['latitude'];
        $lng = (float) $data['longitude'];
        $accuracy = (float) ($data['accuracy_m'] ?? 9999);

        if ($accuracy > 50) {
            throw new ApiException(
                sprintf(
                    'Akurasi GPS terlalu rendah (±%d m, maksimal 50 m). Pindah ke area terbuka lalu coba lagi.',
                    round($accuracy),
                ),
                422,
                errorCode: 'low_accuracy',
            );
        }

        return [$lat, $lng, $accuracy];
    }
}
