<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use PDOException;

final class RegisterController
{
    public function handle(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $usernameInput = $input['username'] ?? '';
        $emailInput = $input['email'] ?? '';
        $passwordInput = $input['password'] ?? '';
        $nameInput = $input['nama'] ?? '';
        $phoneInput = $input['no_telepon'] ?? '';
        if (!is_string($usernameInput) || !is_string($emailInput) ||
            !is_string($passwordInput) || !is_string($nameInput) || !is_string($phoneInput)) {
            ApiResponse::json(false, 'Format data registrasi tidak valid', null, 422);
        }
        $username = trim($usernameInput);
        $email = strtolower(trim($emailInput));
        $password = $passwordInput;
        $nama = trim($nameInput);
        $phone = trim($phoneInput);

        if (!preg_match('/^[A-Za-z0-9._-]{4,50}$/D', $username) ||
            strlen($password) < 8 || strlen($password) > 72 ||
            strlen($nama) > 100 || strlen($phone) > 30 || strlen($email) > 120 ||
            !filter_var($email, FILTER_VALIDATE_EMAIL)) {
            ApiResponse::json(false, 'Nama atau kontak tidak valid; username 4-50 karakter, email valid, dan password 8-72 byte wajib diisi', null, 422);
        }

        $pdo = Database::connection();
        try {
            $pdo->beginTransaction();
            $check = $pdo->prepare('SELECT id FROM users WHERE username = :username LIMIT 1');
            $check->execute(['username' => $username]);
            if ($check->fetch()) {
                $pdo->rollBack();
                ApiResponse::json(false, 'Username sudah digunakan', null, 409);
            }

            $identityCheck = $pdo->prepare(
                'SELECT username, email FROM users
                 WHERE username = :email_as_username
                    OR LOWER(email) = :email_as_email
                    OR LOWER(email) = :username_as_email
                 LIMIT 1'
            );
            $identityCheck->execute([
                'email_as_username' => $email,
                'email_as_email' => $email,
                'username_as_email' => strtolower($username),
            ]);
            $existingIdentity = $identityCheck->fetch();
            if ($existingIdentity) {
                $pdo->rollBack();
                ApiResponse::json(false, 'Username atau email sudah digunakan akun lain', null, 409);
            }

            $statement = $pdo->prepare(
                "INSERT INTO users (username, password_hash, nama, no_telepon, email, role)
                 VALUES (:username, :password_hash, :nama, :phone, :email, 'customer')"
            );
            $statement->execute([
                'username' => $username,
                'password_hash' => password_hash($password, PASSWORD_DEFAULT),
                'nama' => $nama,
                'phone' => $phone,
                'email' => $email,
            ]);
            $userId = (int)$pdo->lastInsertId();

            $member = $pdo->prepare(
                'INSERT INTO members (user_id, kode_member, nama, no_telepon, email)
                 VALUES (:user_id, :kode, :nama, :phone, :email)'
            );
            $member->execute([
                'user_id' => $userId,
                'kode' => 'MBR-' . date('YmdHis') . random_int(10, 99),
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
                $duplicate = $pdo->prepare('SELECT id FROM users WHERE username = :username LIMIT 1');
                $duplicate->execute(['username' => $username]);
                if ($duplicate->fetch()) {
                    ApiResponse::json(false, 'Username sudah digunakan', null, 409);
                }
                $duplicateEmail = $pdo->prepare(
                    'SELECT id FROM users WHERE LOWER(email) = :email LIMIT 1'
                );
                $duplicateEmail->execute(['email' => $email]);
                if ($duplicateEmail->fetch()) {
                    ApiResponse::json(false, 'Email sudah digunakan', null, 409);
                }
            }
            throw $exception;
        }

        ApiResponse::json(true, 'Registrasi berhasil', ['id' => $userId], 201);
    }
}
