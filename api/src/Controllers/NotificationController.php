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

final class NotificationController
{
    public function handle(): void
    {
        $user = AuthService::currentUser();
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $reminder = Database::connection()->prepare(
                "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                 SELECT m.user_id, b.id, 'Pengingat jadwal',
                        CONCAT('Booking ', b.kode_booking, ' dijadwalkan besok di ', l.nama, '.')
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 WHERE m.user_id = :user_id
                   AND b.tanggal_main = DATE_ADD(CURRENT_DATE, INTERVAL 1 DAY)
                   AND b.status NOT IN ('batal', 'selesai')
                   AND NOT EXISTS (
                       SELECT 1 FROM notifications n
                       WHERE n.booking_id = b.id AND n.user_id = m.user_id
                         AND n.judul = 'Pengingat jadwal'
                   )"
            );
            $reminder->execute(['user_id' => $user['id']]);

            $statement = Database::connection()->prepare(
                'SELECT id, booking_id, judul, pesan, dibaca, created_at
                 FROM notifications WHERE user_id = :user_id
                 ORDER BY created_at DESC LIMIT 50'
            );
            $statement->execute(['user_id' => $user['id']]);
            ApiResponse::json(true, 'Notifikasi berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'PUT') {
            $input = Request::json();
            if (($input['semua'] ?? false) === true) {
                $statement = Database::connection()->prepare(
                    'UPDATE notifications SET dibaca = 1 WHERE user_id = :user_id'
                );
                $statement->execute(['user_id' => $user['id']]);
                ApiResponse::json(true, 'Semua notifikasi ditandai sudah dibaca');
            }

            $notificationId = (int)($input['id'] ?? 0);
            if ($notificationId < 1) {
                ApiResponse::json(false, 'ID notifikasi tidak valid', null, 422);
            }
            $statement = Database::connection()->prepare(
                'UPDATE notifications SET dibaca = 1
                 WHERE id = :id AND user_id = :user_id'
            );
            $statement->execute(['id' => $notificationId, 'user_id' => $user['id']]);
            ApiResponse::json(true, 'Notifikasi ditandai sudah dibaca');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
