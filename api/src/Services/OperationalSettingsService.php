<?php
declare(strict_types=1);

namespace App\Services;

use App\Core\Database;

final class OperationalSettingsService
{
    public static function hours(): array
    {
        $statement = Database::connection()->query(
            'SELECT jam_buka, jam_tutup FROM operational_settings WHERE id = 1 LIMIT 1'
        );

        return $statement->fetch() ?: ['jam_buka' => null, 'jam_tutup' => null];
    }
}
