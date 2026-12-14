<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Task extends Model
{
    protected $fillable = ['title', 'description', 'priority', 'work_location_id', 'created_by', 'due_at'];

    protected function casts(): array
    {
        return ['due_at' => 'datetime'];
    }

    public function workLocation(): BelongsTo
    {
        return $this->belongsTo(WorkLocation::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(TaskAssignment::class);
    }

    /**
     * Status agregat tugas, sama dengan logika frontend.
     */
    public function aggregatedStatus(): string
    {
        $statuses = $this->assignments->pluck('status');

        if ($statuses->isEmpty()) {
            return 'todo';
        }

        if ($statuses->contains('submitted')) {
            return 'submitted';
        }

        if ($statuses->every(fn ($s) => $s === 'approved')) {
            return 'approved';
        }

        if ($statuses->contains(fn ($s) => in_array($s, ['in_progress', 'revision_requested'], true))) {
            return 'in_progress';
        }

        return 'todo';
    }
}
