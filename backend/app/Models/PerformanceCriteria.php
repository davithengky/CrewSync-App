<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PerformanceCriteria extends Model
{
    protected $table = 'performance_criteria';

    protected $fillable = ['name', 'weight', 'is_active'];

    protected function casts(): array
    {
        return [
            'weight' => 'float',
            'is_active' => 'boolean',
        ];
    }

    public function items(): HasMany
    {
        return $this->hasMany(PerformanceReviewItem::class, 'criteria_id');
    }
}
