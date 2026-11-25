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

    /** Notify active operational users without coupling controllers to user lookup. */
    public static function createForRoles(
        array $roles,
        string $title,
        string $message,
        ?int $bookingId = null,
        ?int $exceptUserId = null,
    ): void {
        $roles = array_values(array_unique(array_filter(
            $roles,
            static fn($role): bool => is_string($role) && $role !== '',
        )));
        if ($roles === []) {
            return;
        }

        $parameters = [];
        $placeholders = [];
        foreach ($roles as $index => $role) {
            $key = 'role_' . $index;
            $placeholders[] = ':' . $key;
            $parameters[$key] = $role;
        }
        if ($exceptUserId !== null) {
            $parameters['except_user_id'] = $exceptUserId;
        }

        $query = 'SELECT id FROM users WHERE aktif = 1 AND role IN (' .
            implode(', ', $placeholders) . ')';
        if ($exceptUserId !== null) {
            $query .= ' AND id <> :except_user_id';
        }

        $statement = Database::connection()->prepare($query);
        $statement->execute($parameters);
        foreach ($statement->fetchAll(\PDO::FETCH_COLUMN) as $userId) {
            self::create((int)$userId, $title, $message, $bookingId);
        }
    }
}
