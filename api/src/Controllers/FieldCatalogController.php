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

final class FieldCatalogController
{
    public function handle(): void
    {
        AuthService::currentUser();
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $statement = Database::connection()->query(
            "SELECT l.id, l.kode, l.nama, l.deskripsi, l.fasilitas,
                    l.foto, l.harga_per_jam, l.status
             FROM lapangan l
             WHERE l.status = 'aktif'
             ORDER BY l.nama ASC"
        );

        ApiResponse::json(true, 'Katalog lapangan berhasil dimuat', $statement->fetchAll());
    }
}
