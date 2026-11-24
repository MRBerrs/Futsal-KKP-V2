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
            $nama = trim((string)($input['nama'] ?? ''));
            $telepon = trim((string)($input['no_telepon'] ?? ''));
            if ($nama === '' || $telepon === '') {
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
                    'email' => $input['email'] ?? null,
                    'alamat' => $input['alamat'] ?? null,
                ]);
                ApiResponse::json(true, 'Member berhasil ditambahkan', ['id' => Database::connection()->lastInsertId()], 201);
            }

            $id = (int)($input['id'] ?? 0);
            if ($id < 1) {
                ApiResponse::json(false, 'ID member tidak valid', null, 422);
            }
            $statement = Database::connection()->prepare(
                'UPDATE members SET nama = :nama, no_telepon = :telepon,
                 email = :email, alamat = :alamat, aktif = :aktif WHERE id = :id'
            );
            $statement->execute([
                'id' => $id,
                'nama' => $nama,
                'telepon' => $telepon,
                'email' => $input['email'] ?? null,
                'alamat' => $input['alamat'] ?? null,
                'aktif' => (int)($input['aktif'] ?? 1),
            ]);
            ApiResponse::json(true, 'Member berhasil diubah');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
