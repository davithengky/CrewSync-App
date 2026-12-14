<?php

namespace App\Providers;

use Illuminate\Support\Carbon;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Format tanggal lokal (mis. "14 Des 2026") untuk notifikasi & laporan.
        Carbon::setLocale(config('app.locale', 'id'));
    }
}
