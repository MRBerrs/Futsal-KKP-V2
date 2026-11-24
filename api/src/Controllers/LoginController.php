<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;

final class LoginController
{
    public function handle(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $identifier = trim((string)($input['username'] ?? $input['identifier'] ?? ''));
        $password = (string)($input['password'] ?? '');

        if ($identifier === '' || $password === '') {
            ApiResponse::json(false, 'Username/email dan password wajib diisi', null, 422);
        }

        $statement = Database::connection()->prepare(
            'SELECT id, username, password_hash, nama, email, no_telepon, role FROM users
             WHERE (username = :username OR LOWER(email) = :email) AND aktif = 1 LIMIT 1'
        );
        $statement->execute([
            'username' => $identifier,
            'email' => strtolower($identifier),
        ]);
        $user = $statement->fetch();

        if (!$user || !password_verify($password, $user['password_hash'])) {
            ApiResponse::json(false, 'Username atau password salah', null, 401);
        }

        $plainToken = bin2hex(random_bytes(32));
        Database::connection()->exec('DELETE FROM api_tokens WHERE expires_at < NOW()');
        $tokenStatement = Database::connection()->prepare(
            'INSERT INTO api_tokens (user_id, token, expires_at)
             VALUES (:user_id, :token, DATE_ADD(NOW(), INTERVAL 7 DAY))'
        );
        $tokenStatement->execute([
            'user_id' => $user['id'],
            'token' => hash('sha256', $plainToken),
        ]);

        unset($user['password_hash']);
        $user['token'] = $plainToken;
        ApiResponse::json(true, 'Login berhasil', $user);
    }
}
