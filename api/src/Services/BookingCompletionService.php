<?php
declare(strict_types=1);

namespace App\Services;

use App\Core\Database;

final class BookingCompletionService
{
    public static function completeExpired(): int
    {
        $statement = Database::connection()->prepare(
            "UPDATE booking b
             INNER JOIN jadwal j ON j.id = b.jadwal_id
             SET b.status = 'selesai'
             WHERE b.status = 'konfirmasi'
               AND TIMESTAMP(b.tanggal_main, j.jam_selesai) <= NOW()"
        );
        $statement->execute();
        return $statement->rowCount();
    }
}
