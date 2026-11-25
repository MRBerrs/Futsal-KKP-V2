<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\LoginAttemptLimiter;

final class LoginController
{
    public function handle(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $identifierInput = $input['username'] ?? $input['identifier'] ?? '';
        $passwordInput = $input['password'] ?? '';
        if (!is_string($identifierInput) || !is_string($passwordInput)) {
            ApiResponse::json(false, 'Username/email dan password tidak valid', null, 422);
        }
        $identifier = trim($identifierInput);
        $password = $passwordInput;

        if ($identifier === '' || strlen($identifier) > 200 ||
            $password === '' || strlen($password) > 72) {
            ApiResponse::json(false, 'Username/email dan password wajib diisi', null, 422);
        }

        $pdo = Database::connection();
        $attemptKey = LoginAttemptLimiter::key($identifier);
        LoginAttemptLimiter::cleanup($pdo);
        if (LoginAttemptLimiter::isBlocked($pdo, $attemptKey)) {
            ApiResponse::json(
                false,
                'Terlalu banyak percobaan login. Coba lagi nanti.',
                null,
                429,
            );
        }

        $statement = $pdo->prepare(
            'SELECT id, username, password_hash, nama, email, no_telepon, role FROM users
             WHERE (username = :username OR LOWER(email) = :email) AND aktif = 1 LIMIT 1'
        );
        $statement->execute([
            'username' => $identifier,
            'email' => strtolower($identifier),
        ]);
        $user = $statement->fetch();

        if (!$user || !password_verify($password, $user['password_hash'])) {
            LoginAttemptLimiter::recordFailure($pdo, $attemptKey);
            ApiResponse::json(false, 'Username atau password salah', null, 401);
        }

        LoginAttemptLimiter::clear($pdo, $attemptKey);
        $plainToken = bin2hex(random_bytes(32));
        $pdo->exec('DELETE FROM api_tokens WHERE expires_at < NOW()');
        $tokenStatement = $pdo->prepare(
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
