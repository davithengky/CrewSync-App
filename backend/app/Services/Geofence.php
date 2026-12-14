<?php

namespace App\Services;

class Geofence
{
    /**
     * Jarak dua koordinat dalam meter (rumus Haversine).
     */
    public static function distance(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earthRadius = 6371000.0;
        $rad = fn (float $deg) => $deg * M_PI / 180;

        $dLat = $rad($lat2 - $lat1);
        $dLng = $rad($lng2 - $lng1);

        $a = sin($dLat / 2) ** 2
            + cos($rad($lat1)) * cos($rad($lat2)) * sin($dLng / 2) ** 2;

        return $earthRadius * 2 * atan2(sqrt($a), sqrt(1 - $a));
    }
}
