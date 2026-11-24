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

final class PaymentProofController
{
    public function handle(): void
    {
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $user = AuthService::currentUser();
        $paymentId = filter_input(INPUT_GET, 'payment_id', FILTER_VALIDATE_INT);
        if (!$paymentId || $paymentId < 1) {
            ApiResponse::json(false, 'ID pembayaran tidak valid', null, 422);
        }

        $statement = Database::connection()->prepare(
            'SELECT p.bukti_pembayaran, b.member_id, m.user_id
             FROM pembayaran p
             INNER JOIN booking b ON b.id = p.booking_id
             INNER JOIN members m ON m.id = b.member_id
             WHERE p.id = :id'
        );
        $statement->execute(['id' => $paymentId]);
        $payment = $statement->fetch();
        if (!$payment || !$payment['bukti_pembayaran']) {
            ApiResponse::json(false, 'Bukti pembayaran tidak ditemukan', null, 404);
        }

        $isAdmin = $user['role'] === 'admin';
        $isOwner = $user['role'] === 'customer'
            && (int)$payment['user_id'] === (int)$user['id'];
        if (!$isAdmin && !$isOwner) {
            ApiResponse::json(false, 'Anda tidak memiliki hak akses', null, 403);
        }

        $filename = basename((string)$payment['bukti_pembayaran']);
        if (!preg_match('/^payment-[0-9]+-[a-f0-9]{16}\.(jpg|png|pdf)$/', $filename, $matches)) {
            ApiResponse::json(false, 'Lokasi bukti pembayaran tidak valid', null, 500);
        }

        $filePath = dirname(__DIR__, 2) . '/uploads/payments/' . $filename;
        if (!is_file($filePath) || !is_readable($filePath)) {
            ApiResponse::json(false, 'Berkas bukti pembayaran tidak tersedia', null, 404);
        }

        $contentTypes = [
            'jpg' => 'image/jpeg',
            'png' => 'image/png',
            'pdf' => 'application/pdf',
        ];
        header('Content-Type: ' . $contentTypes[$matches[1]]);
        header('Content-Length: ' . (string)filesize($filePath));
        header('Content-Disposition: inline; filename="' . $filename . '"');
        header('X-Content-Type-Options: nosniff');
        readfile($filePath);
        exit;
    }
}
