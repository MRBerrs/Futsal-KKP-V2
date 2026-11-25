<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;

final class LogoutController
{
    public function handle(): void
    {
        AuthService::currentUser();
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $token = Request::bearerToken();
        $statement = Database::connection()->prepare('DELETE FROM api_tokens WHERE token = :token');
        $statement->execute(['token' => hash('sha256', (string)$token)]);
        ApiResponse::json(true, 'Logout berhasil');
    }
}
