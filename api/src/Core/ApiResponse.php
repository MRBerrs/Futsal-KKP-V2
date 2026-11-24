<?php
declare(strict_types=1);

namespace App\Core;

final class ApiResponse
{
    public static function json(
        bool $success,
        string $message,
        mixed $data = null,
        int $status = 200,
    ): never {
        http_response_code($status);
        echo json_encode([
            'success' => $success,
            'message' => $message,
            'data' => $data,
        ], JSON_UNESCAPED_UNICODE);
        exit;
    }
}
