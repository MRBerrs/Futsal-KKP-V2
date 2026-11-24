<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;

final class FieldController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                'SELECT id, kode, nama, deskripsi, fasilitas, foto, harga_per_jam, status FROM lapangan ORDER BY nama ASC'
            );
            ApiResponse::json(true, 'Data lapangan berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST' || $method === 'PUT') {
            AuthService::requireRole(['admin']);
            $input = Request::json();
            $nama = trim((string)($input['nama'] ?? ''));
            $harga = (float)($input['harga_per_jam'] ?? 0);
            $deskripsi = trim((string)($input['deskripsi'] ?? ''));
            $fasilitas = trim((string)($input['fasilitas'] ?? ''));
            if ($nama === '' || $harga <= 0) {
                ApiResponse::json(false, 'Nama dan harga lapangan harus valid', null, 422);
            }

            if ($method === 'POST') {
                $kode = trim((string)($input['kode'] ?? ''));
                if ($kode === '') {
                    $kode = 'LAP-' . date('His') . random_int(10, 99);
                }
                $statement = Database::connection()->prepare(
                    'INSERT INTO lapangan (kode, nama, deskripsi, fasilitas, harga_per_jam)
                     VALUES (:kode, :nama, :deskripsi, :fasilitas, :harga)'
                );
                $statement->execute([
                    'kode' => $kode,
                    'nama' => $nama,
                    'deskripsi' => $deskripsi !== '' ? $deskripsi : null,
                    'fasilitas' => $fasilitas !== '' ? $fasilitas : null,
                    'harga' => $harga,
                ]);
                ApiResponse::json(true, 'Lapangan berhasil ditambahkan', ['id' => Database::connection()->lastInsertId()], 201);
            }

            $id = (int)($input['id'] ?? 0);
            if ($id < 1) {
                ApiResponse::json(false, 'ID lapangan tidak valid', null, 422);
            }
            $statement = Database::connection()->prepare(
                'UPDATE lapangan SET nama = :nama, deskripsi = :deskripsi,
                 fasilitas = :fasilitas, harga_per_jam = :harga,
                 status = :status WHERE id = :id'
            );
            $statement->execute([
                'id' => $id,
                'nama' => $nama,
                'harga' => $harga,
                'deskripsi' => $deskripsi !== '' ? $deskripsi : null,
                'fasilitas' => $fasilitas !== '' ? $fasilitas : null,
                'status' => $input['status'] ?? 'aktif',
            ]);
            ApiResponse::json(true, 'Lapangan berhasil diubah');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
