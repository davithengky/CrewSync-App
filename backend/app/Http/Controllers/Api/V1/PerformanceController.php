<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Models\PerformanceCriteria;
use App\Models\PerformanceReview;
use App\Models\PerformanceReviewItem;
use App\Models\User;
use App\Services\AuditLogger;
use App\Services\Notifier;
use App\Support\ApiResponse;
use App\Support\Listing;
use App\Support\Presenter;
use App\Support\UserScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PerformanceController extends Controller
{
    public function criteria(): JsonResponse
    {
        $items = PerformanceCriteria::orderBy('id')->get()
            ->map(fn (PerformanceCriteria $criteria) => Presenter::criteria($criteria));

        return ApiResponse::success($items);
    }

    public function index(Request $request): JsonResponse
    {
        $ids = UserScope::employeeIds($request->user());

        $items = PerformanceReview::with(['employee', 'reviewer', 'items.criteria'])
            ->whereIn('employee_id', $ids)
            ->orderByDesc('period_end')
            ->get();

        [$rows, $meta] = Listing::paginate(
            $items,
            $request,
            fn (PerformanceReview $review) => Presenter::review($review),
            defaultPerPage: 10,
        );

        return ApiResponse::success($rows, meta: $meta);
    }

    public function store(Request $request): JsonResponse
    {
        $actor = $request->user();

        $data = $request->validate([
            'employee_id' => ['required', 'integer', 'exists:users,id'],
            'period_start' => ['required', 'date_format:Y-m-d'],
            'period_end' => ['required', 'date_format:Y-m-d', 'after_or_equal:period_start'],
            'comments' => ['nullable', 'string', 'max:500'],
            'items' => ['required', 'array'],
            'items.*.criteria_id' => ['required', 'integer', 'exists:performance_criteria,id'],
            'items.*.score' => ['required', 'numeric', 'between:0,100'],
        ], [
            'employee_id.required' => 'Karyawan wajib dipilih.',
            'period_start.required' => 'Awal periode wajib diisi.',
            'period_end.required' => 'Akhir periode wajib diisi.',
            'period_end.after_or_equal' => 'Akhir periode tidak boleh sebelum awal periode.',
            'items.required' => 'Semua kriteria wajib dinilai.',
            'items.*.score.between' => 'Nilai setiap kriteria harus antara 0 dan 100.',
        ]);

        $employee = User::findOrFail($data['employee_id']);

        if (! UserScope::has($actor, $employee->id) || $employee->id === $actor->id) {
            throw new ApiException('Anda hanya dapat menilai anggota tim Anda.', 403);
        }

        $criteria = PerformanceCriteria::orderBy('id')->get();
        $scores = collect($data['items'])
            ->mapWithKeys(fn (array $item) => [(int) $item['criteria_id'] => (float) $item['score']]);

        if ($criteria->contains(fn (PerformanceCriteria $c) => ! $scores->has($c->id))) {
            throw ValidationException::withMessages([
                'items' => ['Semua kriteria wajib dinilai.'],
            ]);
        }

        $weightSum = (float) $criteria->sum('weight');
        $weighted = $criteria->sum(fn (PerformanceCriteria $c) => $scores[$c->id] * (float) $c->weight);
        $total = $weightSum === 0.0 ? 0.0 : round($weighted / $weightSum, 2);

        $review = DB::transaction(function () use ($data, $employee, $actor, $criteria, $scores, $total) {
            $review = PerformanceReview::create([
                'employee_id' => $employee->id,
                'reviewer_id' => $actor->id,
                'period_start' => $data['period_start'],
                'period_end' => $data['period_end'],
                'total_score' => $total,
                'comments' => filled($data['comments'] ?? null) ? trim($data['comments']) : null,
                'status' => 'final',
            ]);

            foreach ($criteria as $item) {
                PerformanceReviewItem::create([
                    'performance_review_id' => $review->id,
                    'criteria_id' => $item->id,
                    'score' => $scores[$item->id],
                ]);
            }

            return $review;
        });

        Notifier::send(
            $employee->id,
            'performance',
            'Evaluasi kinerja baru',
            'Review periode '.$review->period_start->translatedFormat('d M Y')
                .' – '.$review->period_end->translatedFormat('d M Y').' tersedia.',
            '/performance',
        );

        AuditLogger::log($actor, 'performance.review', 'performance_review', $review->id);

        $review->load(['employee', 'reviewer', 'items.criteria']);

        return ApiResponse::success(
            Presenter::review($review),
            'Review kinerja disimpan',
            status: 201,
        );
    }
}
