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

final class CustomerPaymentController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['customer']);
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $bookingId = (int)($_POST['booking_id'] ?? 0);
        $amount = (float)($_POST['jumlah'] ?? 0);
        $method = trim((string)($_POST['metode'] ?? ''));
        $allowedMethods = ['transfer', 'qris'];

        if ($bookingId < 1 || $amount <= 0 || !in_array($method, $allowedMethods, true)) {
            ApiResponse::json(false, 'Data pembayaran tidak valid', null, 422);
        }

        $pdo = Database::connection();
        $pdo->beginTransaction();
        $bookingStatement = $pdo->prepare(
            "SELECT b.id, b.total_harga, m.user_id
             FROM booking b INNER JOIN members m ON m.id = b.member_id
             WHERE b.id = :booking_id AND m.user_id = :user_id AND b.status <> 'batal'
             FOR UPDATE"
        );
        $bookingStatement->execute(['booking_id' => $bookingId, 'user_id' => $user['id']]);
        $booking = $bookingStatement->fetch();
        if (!$booking) {
            $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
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
                'Pembayaran sebelumnya masih menunggu verifikasi admin',
                422,
            );
        }

        $paidStatement = $pdo->prepare(
            "SELECT COALESCE(SUM(jumlah), 0)
             FROM pembayaran
             WHERE booking_id = :booking_id
               AND status_verifikasi <> 'ditolak'"
        );
        $paidStatement->execute(['booking_id' => $bookingId]);
        $alreadyPaid = (float)$paidStatement->fetchColumn();
        $remaining = (float)$booking['total_harga'] - $alreadyPaid;

        if ($remaining <= 0) {
            $this->rejectTransaction($pdo, 'Booking ini sudah lunas atau pembayaran sebelumnya masih menunggu verifikasi', 422);
        }
        if ($amount > $remaining) {
            $this->rejectTransaction($pdo, 'Jumlah pembayaran melebihi sisa tagihan (Rp ' . number_format($remaining, 0, ',', '.') . ')', 422);
        }

        if ($alreadyPaid <= 0) {
            $minimumDpStatement = Database::connection()->query(
                'SELECT minimal_dp FROM operational_settings WHERE id = 1 LIMIT 1'
            );
            $minimumDpPercent = (float)($minimumDpStatement->fetchColumn() ?: 0);
            $minimumDpAmount = (float)$booking['total_harga'] * $minimumDpPercent / 100;
            if ($amount < $minimumDpAmount) {
                $this->rejectTransaction($pdo, 'Pembayaran pertama minimal ' . number_format($minimumDpPercent, 0, ',', '.') . '% dari total booking', 422);
            }
        }

        $filePath = null;
        if ($method !== 'tunai' &&
            (!isset($_FILES['bukti']) || $_FILES['bukti']['error'] !== UPLOAD_ERR_OK)) {
            $this->rejectTransaction($pdo, 'Bukti pembayaran wajib diunggah untuk transfer/QRIS', 422);
        }

        if (isset($_FILES['bukti']) && $_FILES['bukti']['error'] === UPLOAD_ERR_OK) {
            if ($_FILES['bukti']['size'] > 5 * 1024 * 1024) {
                $this->rejectTransaction($pdo, 'Ukuran bukti pembayaran maksimal 5 MB', 422);
            }
            $mimeToExtension = [
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'application/pdf' => 'pdf',
            ];
            $mime = mime_content_type($_FILES['bukti']['tmp_name']);
            if (!isset($mimeToExtension[$mime])) {
                $this->rejectTransaction($pdo, 'Format bukti harus JPG, PNG, atau PDF', 422);
            }

            $uploadDir = dirname(__DIR__, 2) . '/uploads/payments';
            if (!is_dir($uploadDir) && !mkdir($uploadDir, 0755, true)) {
                $this->rejectTransaction($pdo, 'Folder upload tidak dapat dibuat', 500);
            }
            $extension = $mimeToExtension[$mime];
            $filename = 'payment-' . $bookingId . '-' . bin2hex(random_bytes(8)) . '.' . $extension;
            $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
            if (!move_uploaded_file($_FILES['bukti']['tmp_name'], $target)) {
                $this->rejectTransaction($pdo, 'Bukti pembayaran gagal disimpan', 500);
            }
            $filePath = 'uploads/payments/' . $filename;
        }

        $status = ($alreadyPaid + $amount) >= (float)$booking['total_harga'] ? 'lunas' : 'dp';
        try {
            $statement = $pdo->prepare(
                "INSERT INTO pembayaran
                 (booking_id, jumlah, metode, bukti_pembayaran, status, status_verifikasi, dicatat_oleh)
                 VALUES (:booking, :jumlah, :metode, :bukti, :status, 'pending', :user)"
            );
            $statement->execute([
                'booking' => $bookingId,
                'jumlah' => $amount,
                'metode' => $method,
                'bukti' => $filePath,
                'status' => $status,
                'user' => $user['id'],
            ]);
            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            if ($filePath !== null) {
                $savedProof = dirname(__DIR__, 2) . DIRECTORY_SEPARATOR . $filePath;
                if (is_file($savedProof)) {
                    unlink($savedProof);
                }
            }
            throw $exception;
        }

        NotificationService::create(
            (int)$user['id'],
            'Pembayaran diterima',
            'Pembayaran untuk booking Anda sudah dikirim dan menunggu verifikasi Admin.',
            $bookingId,
        );

        ApiResponse::json(true, 'Pembayaran berhasil dikirim dan menunggu verifikasi Admin', [
            'status' => $status,
            'status_verifikasi' => 'pending',
        ]);
    }

    private function rejectTransaction(PDO $pdo, string $message, int $status): never
    {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        ApiResponse::json(false, $message, null, $status);
    }
}
