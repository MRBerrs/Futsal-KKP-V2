<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\NotificationService;
use App\Services\OperationalSettingsService;

use DateTime;
use PDOException;

final class ProfileController
{
    public function handle(): void
    {
        $user = AuthService::currentUser();
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->prepare(
                'SELECT id, username, nama, no_telepon, email, role, foto_profil
                 FROM users WHERE id = :id'
            );
            $statement->execute(['id' => $user['id']]);
            ApiResponse::json(true, 'Profil berhasil dimuat', $statement->fetch());
        }

        if ($method === 'PUT') {
            $input = Request::json();
            $nama = trim((string)($input['nama'] ?? ''));
            $phone = trim((string)($input['no_telepon'] ?? ''));
            $email = strtolower(trim((string)($input['email'] ?? '')));
            if ($nama === '' || $phone === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
                ApiResponse::json(false, 'Nama, nomor telepon, dan email valid wajib diisi', null, 422);
            }

            $duplicate = Database::connection()->prepare(
                'SELECT id FROM users WHERE LOWER(email) = :email AND id <> :id LIMIT 1'
            );
            $duplicate->execute(['email' => $email, 'id' => $user['id']]);
            if ($duplicate->fetch()) {
                ApiResponse::json(false, 'Email sudah digunakan akun lain', null, 409);
            }

            $pdo = Database::connection();
            try {
                $pdo->beginTransaction();
                $statement = $pdo->prepare(
                    'UPDATE users SET nama = :nama, no_telepon = :phone, email = :email
                     WHERE id = :id'
                );
                $statement->execute([
                    'id' => $user['id'],
                    'nama' => $nama,
                    'phone' => $phone,
                    'email' => $email,
                ]);

                $memberStatement = $pdo->prepare(
                    'UPDATE members
                     SET nama = :nama, no_telepon = :phone, email = :email
                     WHERE user_id = :user_id'
                );
                $memberStatement->execute([
                    'user_id' => $user['id'],
                    'nama' => $nama,
                    'phone' => $phone,
                    'email' => $email,
                ]);
                $pdo->commit();
            } catch (PDOException $exception) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                if ($exception->getCode() === '23000') {
                    ApiResponse::json(false, 'Email sudah digunakan akun lain', null, 409);
                }
                throw $exception;
            }

            ApiResponse::json(true, 'Profil berhasil diperbarui');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
