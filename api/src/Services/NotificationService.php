<?php
declare(strict_types=1);

namespace App\Services;

use App\Core\Database;

final class NotificationService
{
    public static function create(
        int $userId,
        string $title,
        string $message,
        ?int $bookingId = null,
    ): void {
        $statement = Database::connection()->prepare(
            'INSERT INTO notifications (user_id, booking_id, judul, pesan)
             VALUES (:user_id, :booking_id, :judul, :pesan)'
        );
        $statement->execute([
            'user_id' => $userId,
            'booking_id' => $bookingId,
            'judul' => $title,
            'pesan' => $message,
        ]);
    }
}
