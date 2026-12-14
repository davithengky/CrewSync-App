<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\Schedule;
use App\Models\Shift;
use App\Models\User;
use App\Models\WorkLocation;
use Carbon\Carbon;
use Illuminate\Support\Facades\Validator;

class ScheduleService
{
    /**
     * Validasi input jadwal + hitung start_at/end_at.
     *
     * @return array<string, mixed>
     */
    public function build(array $data, ?int $ignoreScheduleId = null): array
    {
        $validator = Validator::make($data, [
            'employee_id' => ['required', 'integer'],
            'shift_id' => ['required', 'integer'],
            'work_location_id' => ['required', 'integer'],
            'work_date' => ['required', 'date_format:Y-m-d'],
            'start_time' => ['required', 'date_format:H:i'],
            'end_time' => ['required', 'date_format:H:i'],
            'notes' => ['nullable', 'string', 'max:255'],
        ]);

        $validator->after(function ($validator) use ($data, $ignoreScheduleId) {
            $employee = User::find($data['employee_id'] ?? 0);
            $shift = Shift::find($data['shift_id'] ?? 0);
            $location = WorkLocation::find($data['work_location_id'] ?? 0);
            $errors = [];

            if ($employee === null) {
                $errors['employee_id'] = ['Karyawan wajib dipilih.'];
            } elseif (! $employee->is_active) {
                $errors['employee_id'] = ['Karyawan nonaktif tidak boleh memperoleh jadwal baru.'];
            }

            if ($shift === null) {
                $errors['shift_id'] = ['Shift wajib dipilih.'];
            } elseif (! $shift->is_active) {
                $errors['shift_id'] = ['Shift tidak aktif tidak dapat digunakan.'];
            }

            if ($location === null) {
                $errors['work_location_id'] = ['Lokasi kerja wajib dipilih.'];
            } elseif (! $location->is_active) {
                $errors['work_location_id'] = ['Lokasi nonaktif tidak dapat digunakan untuk jadwal baru.'];
            }

            if ($errors !== []) {
                foreach ($errors as $field => $messages) {
                    foreach ($messages as $message) {
                        $validator->errors()->add($field, $message);
                    }
                }

                return;
            }

            [$start, $end] = $this->buildRange($data['work_date'], $data['start_time'], $data['end_time']);

            $clash = Schedule::query()
                ->where('employee_id', $employee->id)
                ->where('status', '!=', 'cancelled')
                ->when($ignoreScheduleId !== null, fn ($q) => $q->where('id', '!=', $ignoreScheduleId))
                ->where('start_at', '<', $end)
                ->where('end_at', '>', $start)
                ->with('shift')
                ->first();

            if ($clash !== null) {
                throw new ApiException(
                    sprintf(
                        'Jadwal bertabrakan dengan jadwal %s (%s–%s) pada %s.',
                        $clash->shift?->name ?? 'lain',
                        $clash->start_at->format('H:i'),
                        $clash->end_at->format('H:i'),
                        $clash->work_date->translatedFormat('j M Y'),
                    ),
                    409,
                    errorCode: 'schedule_conflict',
                );
            }
        });

        $validator->validate();

        [$start, $end] = $this->buildRange($data['work_date'], $data['start_time'], $data['end_time']);

        return [
            'employee_id' => (int) $data['employee_id'],
            'shift_id' => (int) $data['shift_id'],
            'work_location_id' => (int) $data['work_location_id'],
            'work_date' => $data['work_date'],
            'start_at' => $start,
            'end_at' => $end,
            'notes' => filled($data['notes'] ?? null) ? trim((string) $data['notes']) : null,
        ];
    }

    /**
     * @return array{0: Carbon, 1: Carbon}
     */
    public function buildRange(string $workDate, string $startTime, string $endTime): array
    {
        $start = Carbon::createFromFormat('Y-m-d H:i', "$workDate $startTime");
        $end = Carbon::createFromFormat('Y-m-d H:i', "$workDate $endTime");

        if (! $end->greaterThan($start)) {
            $end->addDay();
        }

        return [$start, $end];
    }
}
