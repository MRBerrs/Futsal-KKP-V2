<?php
declare(strict_types=1);

namespace App\Core;

use PDO;
use PDOException;

final class Database
{
    private static ?PDO $connection = null;

    public static function connection(): PDO
    {
        if (self::$connection instanceof PDO) {
            return self::$connection;
        }

        $host = Environment::value('FUTSAL_DB_HOST', '127.0.0.1');
        $name = Environment::value('FUTSAL_DB_NAME', 'futsal_booking');
        $user = Environment::value('FUTSAL_DB_USER', 'root');
        $password = Environment::value('FUTSAL_DB_PASS', '');
        $dsn = 'mysql:host=' . $host . ';dbname=' . $name . ';charset=utf8mb4';

        try {
            self::$connection = new PDO($dsn, $user, $password, [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
            ]);
        } catch (PDOException $exception) {
            error_log('Database connection failed: ' . $exception->getMessage());
            ApiResponse::json(
                false,
                'Layanan database sedang tidak tersedia. Silakan coba lagi.',
                null,
                500,
            );
        }

        return self::$connection;
    }
}
