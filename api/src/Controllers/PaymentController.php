<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\NotificationService;
use PDO;
use Throwable;

final class PaymentController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                "SELECT p.id, p.booking_id, b.kode_booking, m.nama AS nama_member,
                        p.jumlah, p.metode, p.status, p.catatan_admin,
                        CASE WHEN p.bukti_pembayaran IS NULL THEN NULL
                             ELSE CONCAT('payment_proof.php?payment_id=', p.id)
                        END AS bukti_pembayaran,
                        LOWER(SUBSTRING_INDEX(p.bukti_pembayaran, '.', -1)) AS format_bukti,
                        p.status_verifikasi, p.dibayar_pada, p.created_at
                 FROM pembayaran p
                 INNER JOIN booking b ON b.id = p.booking_id
                 INNER JOIN members m ON m.id = b.member_id
                 ORDER BY p.created_at DESC, p.id DESC"
            );
            ApiResponse::json(true, 'Data pembayaran berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST' || $method === 'PUT') {
            $input = Request::json();
            $bookingId = filter_var($input['booking_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $amountInput = $input['jumlah'] ?? null;
            $amount = is_numeric($amountInput) ? (float)$amountInput : 0.0;
            $methodInput = $input['metode'] ?? null;
            $methodName = is_string($methodInput) ? trim($methodInput) : '';
            if ($bookingId < 1 || !is_finite($amount) || $amount <= 0 ||
                !in_array($methodName, ['tunai', 'transfer', 'qris'], true)) {
                ApiResponse::json(false, 'Data pembayaran tidak valid', null, 422);
            }

            $pdo = Database::connection();
            $pdo->beginTransaction();
            try {
                $bookingStatement = $pdo->prepare(
                    "SELECT b.total_harga, b.status, b.kode_booking, m.user_id,
                            (SELECT cr.status FROM booking_cancellation_requests cr
                             WHERE cr.booking_id = b.id ORDER BY cr.id DESC LIMIT 1) AS status_pembatalan
                     FROM booking b
                     INNER JOIN members m ON m.id = b.member_id
                     WHERE b.id = :id
                     FOR UPDATE"
                );
                $bookingStatement->execute(['id' => $bookingId]);
                $booking = $bookingStatement->fetch();
                if (!$booking) {
                    $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
                }
                if ($booking['status'] === 'batal') {
                    $this->rejectTransaction(
                        $pdo,
                        'Pembayaran tidak dapat dicatat untuk booking yang sudah dibatalkan',
                        422,
                    );
                }
                if ($booking['status_pembatalan'] === 'pending') {
                    $this->rejectTransaction(
                        $pdo,
                        'Pembayaran dikunci selama permintaan pembatalan menunggu keputusan Admin',
                        409,
                    );
                }

                $pendingStatement = $pdo->prepare(
                    "SELECT id FROM pembayaran
                     WHERE booking_id = :booking_id AND status_verifikasi = 'pending'
                     LIMIT 1"
                );
                $pendingStatement->execute(['booking_id' => $bookingId]);
                if ($pendingStatement->fetch()) {
                    $this->rejectTransaction(
                        $pdo,
                        'Selesaikan verifikasi pembayaran customer yang masih menunggu terlebih dahulu',
                        409,
                    );
                }

                $paidStatement = $pdo->prepare(
                    "SELECT COALESCE(SUM(jumlah), 0)
                     FROM pembayaran
                     WHERE booking_id = :booking_id
                       AND status_verifikasi = 'disetujui'"
                );
                $paidStatement->execute(['booking_id' => $bookingId]);
                $alreadyPaid = (float)$paidStatement->fetchColumn();
                $remaining = (float)$booking['total_harga'] - $alreadyPaid;
                if ($remaining <= 0.001) {
                    $this->rejectTransaction($pdo, 'Booking ini sudah lunas', 422);
                }
                if ($amount > $remaining + 0.001) {
                    $this->rejectTransaction(
                        $pdo,
                        'Jumlah pembayaran melebihi sisa tagihan (Rp ' . number_format($remaining, 0, ',', '.') . ')',
                        422,
                    );
                }

                $status = ($alreadyPaid + $amount) >= (float)$booking['total_harga'] - 0.001
                    ? 'lunas'
                    : 'dp';
                $insert = $pdo->prepare(
                    "INSERT INTO pembayaran
                     (booking_id, jumlah, metode, status, status_verifikasi, dibayar_pada, dicatat_oleh)
                     VALUES (:booking, :jumlah, :metode, :status, 'disetujui', NOW(), :user)"
                );
                $insert->execute([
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

                if ($booking['user_id']) {
                    NotificationService::create(
                        (int)$booking['user_id'],
                        'Pembayaran dicatat Admin',
                        'Pembayaran booking ' . $booking['kode_booking'] . ' sebesar Rp ' .
                            number_format($amount, 0, ',', '.') . ' telah dicatat.',
                        $bookingId,
                    );
                }

                $pdo->commit();
            } catch (Throwable $exception) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                throw $exception;
            }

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
