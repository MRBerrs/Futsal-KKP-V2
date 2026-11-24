<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use PDO;

final class PaymentController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                "SELECT p.id, p.booking_id, b.kode_booking, m.nama AS nama_member,
                        p.jumlah, p.metode,
                        p.status,
                        CASE WHEN p.bukti_pembayaran IS NULL THEN NULL
                             ELSE CONCAT('payment_proof.php?payment_id=', p.id)
                        END AS bukti_pembayaran,
                        LOWER(SUBSTRING_INDEX(p.bukti_pembayaran, '.', -1)) AS format_bukti,
                        p.status_verifikasi,
                        p.dibayar_pada, p.created_at
                 FROM pembayaran p
                 INNER JOIN booking b ON b.id = p.booking_id
                 INNER JOIN members m ON m.id = b.member_id
                 ORDER BY p.created_at DESC"
            );
            ApiResponse::json(true, 'Data pembayaran berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST' || $method === 'PUT') {
            $input = Request::json();
            $bookingId = (int)($input['booking_id'] ?? 0);
            $amount = (float)($input['jumlah'] ?? 0);
            $methodName = (string)($input['metode'] ?? '');
            if ($bookingId < 1 || $amount <= 0 || !in_array($methodName, ['tunai', 'transfer', 'qris'], true)) {
                ApiResponse::json(false, 'Data pembayaran tidak valid', null, 422);
            }

            $pdo = Database::connection();
            $pdo->beginTransaction();
            $bookingStatement = $pdo->prepare('SELECT total_harga FROM booking WHERE id = :id FOR UPDATE');
            $bookingStatement->execute(['id' => $bookingId]);
            $booking = $bookingStatement->fetch();
            if (!$booking) {
                $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
            }

            $paidStatement = $pdo->prepare(
                "SELECT COALESCE(SUM(jumlah), 0)
                 FROM pembayaran
                 WHERE booking_id = :booking_id AND status_verifikasi <> 'ditolak'"
            );
            $paidStatement->execute(['booking_id' => $bookingId]);
            $alreadyPaid = (float)$paidStatement->fetchColumn();
            $remaining = (float)$booking['total_harga'] - $alreadyPaid;
            if ($amount > $remaining) {
                $this->rejectTransaction($pdo, 'Jumlah pembayaran melebihi sisa tagihan', 422);
            }

            $status = ($alreadyPaid + $amount) >= (float)$booking['total_harga'] ? 'lunas' : 'dp';
            $statement = $pdo->prepare(
                "INSERT INTO pembayaran
                 (booking_id, jumlah, metode, status, status_verifikasi, dibayar_pada, dicatat_oleh)
                 VALUES (:booking, :jumlah, :metode, :status, 'disetujui', NOW(), :user)"
            );
            $statement->execute([
                'booking' => $bookingId,
                'jumlah' => $amount,
                'metode' => $methodName,
                'status' => $status,
                'user' => $user['id'],
            ]);
            $pdo->prepare(
                "UPDATE booking SET status = 'konfirmasi'
                 WHERE id = :id AND status = 'pending'"
            )->execute(['id' => $bookingId]);
            $pdo->commit();
            ApiResponse::json(true, 'Pembayaran berhasil disimpan', ['status' => $status]);
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }

    private function rejectTransaction(PDO $pdo, string $message, int $status): never
    {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        ApiResponse::json(false, $message, null, $status);
    }
}
