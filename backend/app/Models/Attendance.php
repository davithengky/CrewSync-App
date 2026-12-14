<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Attendance extends Model
{
    protected $fillable = [
        'schedule_id', 'employee_id', 'check_in_at', 'check_out_at',
        'check_in_lat', 'check_in_lng', 'check_out_lat', 'check_out_lng',
        'check_in_distance_m', 'check_in_accuracy_m', 'check_out_accuracy_m',
        'status', 'notes',
    ];

    protected function casts(): array
    {
        return [
            'check_in_at' => 'datetime',
            'check_out_at' => 'datetime',
            'check_in_lat' => 'float',
            'check_in_lng' => 'float',
            'check_out_lat' => 'float',
            'check_out_lng' => 'float',
            'check_in_distance_m' => 'float',
            'check_in_accuracy_m' => 'float',
            'check_out_accuracy_m' => 'float',
        ];
    }

    public function schedule(): BelongsTo
    {
        return $this->belongsTo(Schedule::class);
    }

    public function employee(): BelongsTo
    {
        return $this->belongsTo(User::class, 'employee_id');
    }

    public function corrections(): HasMany
    {
        return $this->hasMany(AttendanceCorrection::class);
    }

    /**
     * Status efektif: present / late / corrected / incomplete.
     */
    public function effectiveStatus(): string
    {
        if ($this->status === 'corrected') {
            return 'corrected';
        }

        if ($this->check_out_at === null && $this->schedule !== null
            && now()->greaterThan($this->schedule->end_at)) {
            return 'incomplete';
        }

        return $this->status;
    }
}
