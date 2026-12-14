<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Schedule extends Model
{
    protected $fillable = [
        'employee_id', 'shift_id', 'work_location_id', 'work_date', 'start_at', 'end_at',
        'status', 'published_at', 'created_by', 'notes',
    ];

    protected function casts(): array
    {
        return [
            'work_date' => 'date',
            'start_at' => 'datetime',
            'end_at' => 'datetime',
            'published_at' => 'datetime',
        ];
    }

    public function employee(): BelongsTo
    {
        return $this->belongsTo(User::class, 'employee_id');
    }

    public function shift(): BelongsTo
    {
        return $this->belongsTo(Shift::class);
    }

    public function workLocation(): BelongsTo
    {
        return $this->belongsTo(WorkLocation::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function attendance(): HasOne
    {
        return $this->hasOne(Attendance::class);
    }

    public function histories(): HasMany
    {
        return $this->hasMany(ScheduleHistory::class);
    }

    public function isDraft(): bool
    {
        return $this->status === 'draft';
    }
}
