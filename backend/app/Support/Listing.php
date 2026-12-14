<?php

namespace App\Support;

use Illuminate\Http\Request;
use Illuminate\Support\Collection;

/**
 * Helper paginasi in-memory agar envelope meta selalu konsisten
 * (page, per_page, total, last_page) dengan yang dibaca frontend.
 */
class Listing
{
    /**
     * @return array{0: array<int, mixed>, 1: array<string, mixed>}
     */
    public static function paginate(
        Collection $items,
        Request $request,
        callable $map,
        int $defaultPerPage = 15,
        array $extra = [],
    ): array {
        $page = max(1, (int) $request->query('page', 1));
        $perPage = max(1, (int) $request->query('per_page', $defaultPerPage));
        $total = $items->count();

        $rows = $items->forPage($page, $perPage)
            ->values()
            ->map($map)
            ->values()
            ->all();

        return [
            $rows,
            [
                'page' => $page,
                'per_page' => $perPage,
                'total' => $total,
                'last_page' => max(1, (int) ceil($total / $perPage)),
                ...$extra,
            ],
        ];
    }
}
