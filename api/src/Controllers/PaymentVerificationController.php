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

final class PaymentVerificationController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        if ($_SERVER['REQUEST_METHOD'] !== 'PUT') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $paymentId = (int)($input['pembayaran_id'] ?? 0);
        $verification = (string)($input['status_verifikasi'] ?? '');
        $note = trim((string)($input['catatan_admin'] ?? ''));

        if ($paymentId < 1 || !in_array($verification, ['disetujui', 'ditolak'], true)) {
            ApiResponse::json(false, 'Data verifikasi tidak valid', null, 422);
        }

        $statement = Database::connection()->prepare(
            "UPDATE pembayaran
             SET status_verifikasi = :verification,
                 catatan_admin = :note,
                 dibayar_pada = CASE
                     WHEN :verification_time = 'disetujui' THEN COALESCE(dibayar_pada, NOW())
                     ELSE dibayar_pada
                 END,
                 dicatat_oleh = :admin
             WHERE id = :id"
        );
        $statement->execute([
            'id' => $paymentId,
            'verification' => $verification,
            'verification_time' => $verification,
            'note' => $note === '' ? null : $note,
            'admin' => $user['id'],
        ]);

        if ($statement->rowCount() === 0) {
            ApiResponse::json(false, 'Pembayaran tidak ditemukan', null, 404);
        }

        $userStatement = Database::connection()->prepare(
            'SELECT m.user_id, b.id AS booking_id, b.kode_booking
             FROM pembayaran p
             INNER JOIN booking b ON b.id = p.booking_id
             INNER JOIN members m ON m.id = b.member_id
             WHERE p.id = :id'
        );
        $userStatement->execute(['id' => $paymentId]);
        $customer = $userStatement->fetch();
        if ($customer && $verification === 'disetujui') {
            $bookingUpdate = Database::connection()->prepare(
                "UPDATE booking SET status = 'konfirmasi'
                 WHERE id = :booking_id AND status NOT IN ('batal', 'selesai')"
            );
            $bookingUpdate->execute(['booking_id' => $customer['booking_id']]);
        }

        if ($customer && $customer['user_id']) {
            $message = $verification === 'disetujui'
                ? 'Pembayaran untuk booking ' . $customer['kode_booking'] . ' telah disetujui Admin.'
                : 'Pembayaran untuk booking ' . $customer['kode_booking'] . ' ditolak Admin. ' . ($note !== '' ? $note : 'Silakan periksa kembali bukti pembayaran.');
            NotificationService::create((int)$customer['user_id'], 'Status pembayaran diperbarui', $message, (int)$customer['booking_id']);
        }

        ApiResponse::json(true, 'Status pembayaran berhasil diperbarui', [
            'status_verifikasi' => $verification,
        ]);
    }
}
