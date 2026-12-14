<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Cross-Origin Resource Sharing (CORS)
    |--------------------------------------------------------------------------
    | Flutter Web menjalankan aplikasi dari origin berbeda (localhost:xxxxx),
    | sehingga seluruh endpoint /api/* harus mengizinkan preflight OPTIONS.
    | Konfigurasi ini hanya untuk pengembangan; batasi allowed_origins saat
    | aplikasi dipublikasikan.
    */

    'paths' => ['api/*', 'sanctum/csrf-cookie', 'storage/*'],

    'allowed_methods' => ['*'],

    'allowed_origins' => ['*'],

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    'supports_credentials' => false,

];
