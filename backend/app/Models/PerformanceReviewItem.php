<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PerformanceReviewItem extends Model
{
    public $timestamps = false;

    protected $fillable = ['performance_review_id', 'criteria_id', 'score'];

    protected function casts(): array
    {
        return ['score' => 'float'];
    }

    public function review(): BelongsTo
    {
        return $this->belongsTo(PerformanceReview::class, 'performance_review_id');
    }

    public function criteria(): BelongsTo
    {
        return $this->belongsTo(PerformanceCriteria::class, 'criteria_id');
    }
}
