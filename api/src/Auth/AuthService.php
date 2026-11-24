<?php
declare(strict_types=1);

namespace App\Auth;

use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;

final class AuthService
{
    public static function currentUser(): array
    {
        $token = Request::bearerToken();
        if (!$token) {
            ApiResponse::json(false, 'Token autentikasi diperlukan', null, 401);
        }

        $statement = Database::connection()->prepare(
            'SELECT u.id, u.username, u.nama, u.role FROM users u
             INNER JOIN api_tokens t ON t.user_id = u.id
             WHERE t.token = :token AND u.aktif = 1
             AND (t.expires_at IS NULL OR t.expires_at > NOW())'
        );
        $statement->execute(['token' => hash('sha256', $token)]);
        $user = $statement->fetch();
        if (!$user) {
            ApiResponse::json(false, 'Token tidak valid', null, 401);
        }

        return $user;
    }

    public static function requireRole(array $roles): array
    {
        $user = self::currentUser();
        if (!in_array($user['role'], $roles, true)) {
            ApiResponse::json(false, 'Anda tidak memiliki hak akses', null, 403);
        }

        return $user;
    }
}
