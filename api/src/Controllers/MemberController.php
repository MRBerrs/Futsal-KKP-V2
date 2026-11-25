<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
final class MemberController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                'SELECT id, kode_member, nama, no_telepon, email, alamat, aktif, created_at
                 FROM members ORDER BY nama ASC'
            );
            ApiResponse::json(true, 'Data member berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST' || $method === 'PUT') {
            $input = Request::json();
            $nameInput = $input['nama'] ?? '';
            $phoneInput = $input['no_telepon'] ?? '';
            $emailInput = $input['email'] ?? null;
            $addressInput = $input['alamat'] ?? null;
            if (!is_string($nameInput) || !is_string($phoneInput) ||
                ($emailInput !== null && !is_string($emailInput)) ||
                ($addressInput !== null && !is_string($addressInput))) {
                ApiResponse::json(false, 'Data member tidak valid', null, 422);
            }
            $nama = trim($nameInput);
            $telepon = trim($phoneInput);
            $email = $emailInput === null ? '' : strtolower(trim($emailInput));
            $alamat = $addressInput === null ? '' : trim($addressInput);
            if ($nama === '' || strlen($nama) > 100 || $telepon === '' || strlen($telepon) > 30 ||
                strlen($email) > 120 || ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) ||
                strlen($alamat) > 5000) {
                ApiResponse::json(false, 'Nama dan nomor telepon wajib diisi', null, 422);
            }

            if ($method === 'POST') {
                $kode = 'MEM-' . date('YmdHis') . random_int(10, 99);
                $statement = Database::connection()->prepare(
                    'INSERT INTO members (kode_member, nama, no_telepon, email, alamat)
                     VALUES (:kode, :nama, :telepon, :email, :alamat)'
                );
                $statement->execute([
                    'kode' => $kode,
                    'nama' => $nama,
                    'telepon' => $telepon,
                    'email' => $email === '' ? null : $email,
                    'alamat' => $alamat === '' ? null : $alamat,
                ]);
                ApiResponse::json(true, 'Member berhasil ditambahkan', ['id' => Database::connection()->lastInsertId()], 201);
            }

            $id = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            if ($id < 1) {
                ApiResponse::json(false, 'ID member tidak valid', null, 422);
            }
            $activeInput = $input['aktif'] ?? 1;
            if (is_bool($activeInput)) {
                $active = $activeInput ? 1 : 0;
            } elseif (in_array($activeInput, [0, 1, '0', '1'], true)) {
                $active = (int)$activeInput;
            } else {
                ApiResponse::json(false, 'Status member tidak valid', null, 422);
            }
            $statement = Database::connection()->prepare(
                'UPDATE members SET nama = :nama, no_telepon = :telepon,
                 email = :email, alamat = :alamat, aktif = :aktif WHERE id = :id'
            );
            $statement->execute([
                'id' => $id,
                'nama' => $nama,
                'telepon' => $telepon,
                'email' => $email === '' ? null : $email,
                'alamat' => $alamat === '' ? null : $alamat,
                'aktif' => $active,
            ]);
            ApiResponse::json(true, 'Member berhasil diubah');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
