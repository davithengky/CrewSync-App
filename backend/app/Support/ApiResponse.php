<?php

namespace App\Support;

use Illuminate\Http\JsonResponse;

/**
 * Envelope respons REST API yang dipakai seluruh endpoint CrewSync.
 *
 * { success, message, data, meta }
 */
class ApiResponse
{
    public static function success(
        mixed $data = null,
        string $message = 'Data berhasil diambil',
        array $meta = [],
        int $status = 200,
    ): JsonResponse {
        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'meta' => empty($meta) ? (object) [] : $meta,
        ], $status);
    }

    public static function error(
        string $message,
        int $status = 400,
        array $errors = [],
        ?string $code = null,
    ): JsonResponse {
        $payload = [
            'success' => false,
            'message' => $message,
        ];

        if ($errors !== []) {
            $payload['errors'] = $errors;
        }

        if ($code !== null) {
            $payload['code'] = $code;
        }

        return response()->json($payload, $status);
    }

    /**
     * Potong daftar item sesuai query page/per_page dan bangun meta paginasi.
     *
     * @param  \Illuminate\Support\Collection|array  $items
     */
    public static function paginate($items, int $page, int $perPage): array
    {
        $all = collect($items)->values();
        $page = max(1, $page);
        $perPage = max(1, $perPage);
        $total = $all->count();

        return [
            'items' => $all->forPage($page, $perPage)->values()->all(),
            'meta' => [
                'page' => $page,
                'per_page' => $perPage,
                'total' => $total,
                'last_page' => max(1, (int) ceil($total / $perPage)),
            ],
        ];
    }
}
