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
            $nameInput = $input['nama'] ?? '';
            $priceInput = $input['harga_per_jam'] ?? null;
            $descriptionInput = $input['deskripsi'] ?? '';
            $facilitiesInput = $input['fasilitas'] ?? '';
            if (!is_string($nameInput) || !is_numeric($priceInput) ||
                !is_string($descriptionInput) || !is_string($facilitiesInput)) {
                ApiResponse::json(false, 'Data lapangan tidak valid', null, 422);
            }
            $nama = trim($nameInput);
            $harga = (float)$priceInput;
            $deskripsi = trim($descriptionInput);
            $fasilitas = trim($facilitiesInput);
            if ($nama === '' || strlen($nama) > 100 || !is_finite($harga) ||
                $harga <= 0 || $harga >= 10000000000 ||
                strlen($deskripsi) > 20000 || strlen($fasilitas) > 20000) {
                ApiResponse::json(false, 'Nama, harga, deskripsi, atau fasilitas tidak valid', null, 422);
            }

            if ($method === 'POST') {
                $codeInput = $input['kode'] ?? '';
                if (!is_string($codeInput)) {
                    ApiResponse::json(false, 'Kode lapangan tidak valid', null, 422);
                }
                $kode = trim($codeInput);
                if ($kode === '') {
                    $kode = 'LAP-' . date('His') . random_int(10, 99);
                }
                if (strlen($kode) > 30) {
                    ApiResponse::json(false, 'Kode lapangan maksimal 30 karakter', null, 422);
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

            $id = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            if ($id < 1) {
                ApiResponse::json(false, 'ID lapangan tidak valid', null, 422);
            }
            $statusInput = $input['status'] ?? 'aktif';
            if (!is_string($statusInput) || !in_array($statusInput, ['aktif', 'nonaktif'], true)) {
                ApiResponse::json(false, 'Status lapangan tidak valid', null, 422);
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
                'status' => $statusInput,
            ]);
            ApiResponse::json(true, 'Lapangan berhasil diubah');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
