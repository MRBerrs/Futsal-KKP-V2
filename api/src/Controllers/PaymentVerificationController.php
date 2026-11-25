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

final class PaymentVerificationController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'PUT') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $paymentId = filter_var($input['pembayaran_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
        $verificationInput = $input['status_verifikasi'] ?? null;
        $noteInput = $input['catatan_admin'] ?? '';
        $verification = is_string($verificationInput) ? trim($verificationInput) : '';
        $note = is_string($noteInput) ? trim($noteInput) : '';
        $noteLength = function_exists('mb_strlen')
            ? mb_strlen($note, 'UTF-8')
            : strlen($note);

        if ($paymentId < 1 || !is_string($noteInput) ||
            !in_array($verification, ['disetujui', 'ditolak'], true)) {
            ApiResponse::json(false, 'Data verifikasi tidak valid', null, 422);
        }
        if ($verification === 'ditolak' && $note === '') {
            ApiResponse::json(false, 'Alasan penolakan wajib diisi', null, 422);
        }
        if ($noteLength > 1000) {
            ApiResponse::json(false, 'Catatan Admin maksimal 1000 karakter', null, 422);
        }

        $pdo = Database::connection();
        $referenceStatement = $pdo->prepare(
            'SELECT booking_id FROM pembayaran WHERE id = :id'
        );
        $referenceStatement->execute(['id' => $paymentId]);
        $bookingId = $referenceStatement->fetchColumn();
        if (!$bookingId) {
            ApiResponse::json(false, 'Pembayaran tidak ditemukan', null, 404);
        }

        $pdo->beginTransaction();
        try {
            // Kunci booking sebelum pembayaran, sama seperti endpoint pembayaran.
            $bookingStatement = $pdo->prepare(
                'SELECT b.id, b.kode_booking, b.total_harga, b.status, m.user_id
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 WHERE b.id = :booking_id
                 FOR UPDATE'
            );
            $bookingStatement->execute(['booking_id' => $bookingId]);
            $booking = $bookingStatement->fetch();
            if (!$booking) {
                $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
            }

            $paymentStatement = $pdo->prepare(
                'SELECT id, jumlah, status_verifikasi
                 FROM pembayaran
                 WHERE id = :id AND booking_id = :booking_id
                 FOR UPDATE'
            );
            $paymentStatement->execute([
                'id' => $paymentId,
                'booking_id' => $bookingId,
            ]);
            $payment = $paymentStatement->fetch();
            if (!$payment) {
                $this->rejectTransaction($pdo, 'Pembayaran tidak ditemukan', 404);
            }

            $currentStatus = (string)$payment['status_verifikasi'];
            if ($currentStatus !== 'pending') {
                if ($currentStatus === $verification) {
                    $pdo->commit();
                    ApiResponse::json(true, 'Status pembayaran sudah diproses', [
                        'status_verifikasi' => $currentStatus,
                    ]);
                }
                $this->rejectTransaction(
                    $pdo,
                    'Pembayaran sudah diproses dengan status ' . $currentStatus,
                    409,
                );
            }

            if ($verification === 'disetujui') {
                if ($booking['status'] === 'batal') {
                    $this->rejectTransaction(
                        $pdo,
                        'Pembayaran booking yang sudah dibatalkan tidak dapat disetujui',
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
                if ($alreadyPaid + (float)$payment['jumlah'] > (float)$booking['total_harga'] + 0.001) {
                    $this->rejectTransaction(
                        $pdo,
                        'Persetujuan ini akan membuat total pembayaran melebihi tagihan',
                        409,
                    );
                }
            }

            $update = $pdo->prepare(
                "UPDATE pembayaran
                 SET status_verifikasi = :verification,
                     catatan_admin = :note,
                     dibayar_pada = CASE
                         WHEN :approved = 'disetujui' THEN COALESCE(dibayar_pada, NOW())
                         ELSE dibayar_pada
                     END
                 WHERE id = :id AND status_verifikasi = 'pending'"
            );
            $update->execute([
                'id' => $paymentId,
                'verification' => $verification,
                'approved' => $verification,
                'note' => $note === '' ? null : $note,
            ]);

            if ($verification === 'disetujui') {
                $pdo->prepare(
                    "UPDATE booking SET status = 'konfirmasi'
                     WHERE id = :booking_id AND status NOT IN ('batal', 'selesai')"
                )->execute(['booking_id' => $bookingId]);
            }

            if ($booking['user_id']) {
                $message = $verification === 'disetujui'
                    ? 'Pembayaran untuk booking ' . $booking['kode_booking'] . ' telah disetujui Admin.'
                    : 'Pembayaran untuk booking ' . $booking['kode_booking'] . ' ditolak Admin. ' . $note;
                NotificationService::create(
                    (int)$booking['user_id'],
                    'Status pembayaran diperbarui',
                    $message,
                    (int)$bookingId,
                );
            }

            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }

        ApiResponse::json(true, 'Status pembayaran berhasil diperbarui', [
            'status_verifikasi' => $verification,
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
