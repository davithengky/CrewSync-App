<?php

namespace App\Exceptions;

use Exception;

/**
 * Exception domain dengan status HTTP dan kode error opsional.
 * Contoh: throw new ApiException('Jadwal bertabrakan.', 409, code: 'schedule_conflict');
 */
class ApiException extends Exception
{
    public function __construct(
        string $message,
        public int $status = 400,
        public array $errors = [],
        public ?string $errorCode = null,
    ) {
        parent::__construct($message, $status);
    }
}
