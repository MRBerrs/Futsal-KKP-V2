<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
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

        $requestSize = (int)($_SERVER['CONTENT_LENGTH'] ?? 0);
        $postLimit = $this->iniBytes((string)ini_get('post_max_size'));
        if ($requestSize > 0 && $postLimit > 0 && $requestSize > $postLimit) {
            ApiResponse::json(
                false,
                'Upload melewati batas server. Minta Admin menaikkan post_max_size atau kompres bukti pembayaran.',
                null,
                413,
            );
        }

        $bookingId = filter_var($_POST['booking_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
        $amountInput = $_POST['jumlah'] ?? null;
        $amount = is_numeric($amountInput) ? (float)$amountInput : 0.0;
        $methodInput = $_POST['metode'] ?? null;
        $method = is_string($methodInput) ? trim($methodInput) : '';
        $allowedMethods = ['transfer', 'qris'];

        if ($bookingId < 1 || !is_finite($amount) || $amount <= 0 ||
            !in_array($method, $allowedMethods, true)) {
            ApiResponse::json(false, 'Data pembayaran tidak valid', null, 422);
        }

        $pdo = Database::connection();
        $pdo->beginTransaction();
        $bookingStatement = $pdo->prepare(
            "SELECT b.id, b.kode_booking, b.total_harga, b.status, m.user_id,
                    (SELECT cr.status FROM booking_cancellation_requests cr
                     WHERE cr.booking_id = b.id ORDER BY cr.id DESC LIMIT 1) AS status_pembatalan
             FROM booking b INNER JOIN members m ON m.id = b.member_id
             WHERE b.id = :booking_id AND m.user_id = :user_id
             FOR UPDATE"
        );
        $bookingStatement->execute(['booking_id' => $bookingId, 'user_id' => $user['id']]);
        $booking = $bookingStatement->fetch();
        if (!$booking) {
            $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
        }
        if (in_array($booking['status'], ['batal', 'selesai'], true)) {
            $this->rejectTransaction(
                $pdo,
                'Pembayaran tidak dapat dikirim untuk booking yang sudah batal atau selesai',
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
                'Pembayaran sebelumnya masih menunggu verifikasi admin',
                422,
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

        if ($remaining <= 0) {
            $this->rejectTransaction($pdo, 'Booking ini sudah lunas atau pembayaran sebelumnya masih menunggu verifikasi', 422);
        }
        if ($amount > $remaining) {
            $this->rejectTransaction($pdo, 'Jumlah pembayaran melebihi sisa tagihan (Rp ' . number_format($remaining, 0, ',', '.') . ')', 422);
        }

        if ($alreadyPaid <= 0) {
            $minimumDpStatement = $pdo->query(
                'SELECT minimal_dp FROM operational_settings WHERE id = 1 LIMIT 1'
            );
            $minimumDpPercent = (float)($minimumDpStatement->fetchColumn() ?: 0);
            $minimumDpAmount = (float)$booking['total_harga'] * $minimumDpPercent / 100;
            if ($amount < $minimumDpAmount) {
                $this->rejectTransaction($pdo, 'Pembayaran pertama minimal ' . number_format($minimumDpPercent, 0, ',', '.') . '% dari total booking', 422);
            }
        }

        $filePath = null;
        $proof = $_FILES['bukti'] ?? null;
        if ($method !== 'tunai' && !is_array($proof)) {
            $this->rejectTransaction($pdo, 'Bukti pembayaran wajib diunggah untuk transfer/QRIS', 422);
        }

        if (is_array($proof)) {
            $uploadError = (int)($proof['error'] ?? UPLOAD_ERR_NO_FILE);
            if ($uploadError !== UPLOAD_ERR_OK) {
                $uploadMessage = match ($uploadError) {
                    UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE =>
                        'Ukuran bukti melewati batas upload server. Kompres file atau minta Admin menyesuaikan upload_max_filesize dan post_max_size.',
                    UPLOAD_ERR_PARTIAL => 'Unggahan bukti terputus. Periksa koneksi lalu pilih file kembali.',
                    UPLOAD_ERR_NO_FILE => 'Bukti pembayaran wajib diunggah untuk transfer/QRIS.',
                    UPLOAD_ERR_NO_TMP_DIR, UPLOAD_ERR_CANT_WRITE, UPLOAD_ERR_EXTENSION =>
                        'Server gagal menyimpan berkas sementara. Hubungi Admin.',
                    default => 'Bukti pembayaran gagal diunggah. Pilih file kembali.',
                };
                $httpStatus = in_array($uploadError, [UPLOAD_ERR_INI_SIZE, UPLOAD_ERR_FORM_SIZE], true)
                    ? 413
                    : 422;
                $this->rejectTransaction($pdo, $uploadMessage, $httpStatus);
            }
            if ((int)($proof['size'] ?? 0) > 5 * 1024 * 1024) {
                $this->rejectTransaction($pdo, 'Ukuran bukti pembayaran maksimal 5 MB', 422);
            }
            $temporaryPath = (string)($proof['tmp_name'] ?? '');
            if ($temporaryPath === '' || !is_uploaded_file($temporaryPath)) {
                $this->rejectTransaction($pdo, 'File bukti pembayaran tidak valid. Pilih file kembali.', 422);
            }
            $mimeToExtension = [
                'image/jpeg' => 'jpg',
                'image/png' => 'png',
                'application/pdf' => 'pdf',
            ];
            if (!function_exists('mime_content_type')) {
                $this->rejectTransaction($pdo, 'Server belum mendukung pemeriksaan format file. Hubungi Admin.', 500);
            }
            $mime = mime_content_type($temporaryPath);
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
            if (!move_uploaded_file($temporaryPath, $target)) {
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
            NotificationService::create(
                (int)$user['id'],
                'Pembayaran diterima',
                'Pembayaran untuk booking Anda sudah dikirim dan menunggu verifikasi Admin.',
                $bookingId,
            );
            NotificationService::createForRoles(
                ['admin', 'staff'],
                'Pembayaran perlu diverifikasi',
                'Pembayaran Rp ' . number_format($amount, 0, ',', '.') . ' melalui ' .
                    strtoupper($method) . ' untuk booking ' . $booking['kode_booking'] .
                    ' menunggu pemeriksaan bukti.',
                $bookingId,
            );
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

    private function iniBytes(string $value): int
    {
        $value = trim($value);
        if ($value === '' || $value === '0') {
            return 0;
        }
        if (!preg_match('/^([0-9]+(?:\.[0-9]+)?)\s*([KMG]?)B?$/i', $value, $matches)) {
            return 0;
        }
        $multiplier = match (strtoupper($matches[2])) {
            'K' => 1024,
            'M' => 1024 ** 2,
            'G' => 1024 ** 3,
            default => 1,
        };
        return (int)floor((float)$matches[1] * $multiplier);
    }
}
