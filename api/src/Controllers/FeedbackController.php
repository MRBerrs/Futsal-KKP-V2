<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\FeedbackInput;
use InvalidArgumentException;

final class FeedbackController
{
    public function handle(): void
    {
        $user = AuthService::currentUser();
        $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

        if ($method === 'GET') {
            $mineOnly = ($_GET['mine'] ?? '') === '1' || $user['role'] !== 'admin';
            $sql = 'SELECT f.id, f.user_id, f.kategori, f.judul, f.pesan, f.status,
                           f.tanggapan_admin, f.created_at, f.updated_at,
                           COALESCE(u.nama, \'Akun yang dihapus\') AS nama_pengirim,
                           COALESCE(a.nama, \'\') AS nama_admin
                    FROM app_feedback f
                    LEFT JOIN users u ON u.id = f.user_id
                    LEFT JOIN users a ON a.id = f.dijawab_oleh';
            if ($mineOnly) {
                $sql .= ' WHERE f.user_id = :user_id';
            }
            $sql .= ' ORDER BY f.created_at DESC LIMIT 200';
            $statement = Database::connection()->prepare($sql);
            $statement->execute($mineOnly ? ['user_id' => $user['id']] : []);
            ApiResponse::json(true, 'Masukan berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST') {
            try {
                $feedback = FeedbackInput::fromArray(Request::json());
            } catch (InvalidArgumentException $exception) {
                ApiResponse::json(false, $exception->getMessage(), null, 422);
            }

            $statement = Database::connection()->prepare(
                'INSERT INTO app_feedback (user_id, kategori, judul, pesan)
                 VALUES (:user_id, :kategori, :judul, :pesan)'
            );
            $statement->execute([
                'user_id' => $user['id'],
                'kategori' => $feedback['kategori'],
                'judul' => $feedback['judul'],
                'pesan' => $feedback['pesan'],
            ]);
            ApiResponse::json(
                true,
                'Masukan berhasil dikirim. Terima kasih!',
                ['id' => (int)Database::connection()->lastInsertId()],
                201,
            );
        }

        if ($method === 'PUT') {
            if ($user['role'] !== 'admin') {
                ApiResponse::json(false, 'Hanya admin yang dapat menanggapi masukan', null, 403);
            }
            $input = Request::json();
            $id = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $statusInput = $input['status'] ?? '';
            $status = is_string($statusInput) ? trim($statusInput) : '';
            if ($id < 1 || !in_array($status, ['baru', 'diproses', 'selesai'], true)) {
                ApiResponse::json(false, 'ID atau status masukan tidak valid', null, 422);
            }
            try {
                $response = FeedbackInput::responseText($input['tanggapan_admin'] ?? null);
            } catch (InvalidArgumentException $exception) {
                ApiResponse::json(false, $exception->getMessage(), null, 422);
            }
            if ($status === 'selesai' && $response === '') {
                ApiResponse::json(false, 'Tanggapan wajib diisi sebelum masukan diselesaikan', null, 422);
            }

            $statement = Database::connection()->prepare(
                'UPDATE app_feedback
                 SET status = :status, tanggapan_admin = :tanggapan_admin,
                     dijawab_oleh = :dijawab_oleh
                 WHERE id = :id'
            );
            $statement->execute([
                'id' => $id,
                'status' => $status,
                'tanggapan_admin' => $response === '' ? null : $response,
                'dijawab_oleh' => $response === '' ? null : $user['id'],
            ]);
            ApiResponse::json(true, 'Tanggapan masukan berhasil disimpan');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
