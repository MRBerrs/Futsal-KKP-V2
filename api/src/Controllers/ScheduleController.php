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

final class ScheduleController
{
    public function handle(): void
    {
        AuthService::currentUser();
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $fieldId = (int)($_GET['lapangan_id'] ?? 0);
        $date = trim((string)($_GET['tanggal'] ?? ''));

        if ($fieldId > 0 && $date !== '') {
            $dateValue = DateTime::createFromFormat('Y-m-d', $date);
            if (!$dateValue || $dateValue->format('Y-m-d') !== $date) {
                ApiResponse::json(false, 'Tanggal tidak valid', null, 422);
            }

            $statement = Database::connection()->prepare(
                "SELECT j.id, j.jam_mulai, j.jam_selesai,
                        CASE WHEN EXISTS (
                            SELECT 1
                            FROM booking b
                            INNER JOIN jadwal jb ON jb.id = b.jadwal_id
                            WHERE b.lapangan_id = :lapangan_id
                              AND b.tanggal_main IN (:tanggal, DATE_SUB(:tanggal_previous, INTERVAL 1 DAY))
                              AND b.status <> 'batal'
                              AND CONCAT(b.tanggal_main, ' ', jb.jam_mulai) < CONCAT(:tanggal_end, ' ', j.jam_selesai)
                              AND DATE_ADD(
                                  CONCAT(b.tanggal_main, ' ', jb.jam_mulai),
                                  INTERVAL (b.durasi_jam * 60) MINUTE
                              ) > CONCAT(:tanggal_start, ' ', j.jam_mulai)
                        ) THEN 0 ELSE 1 END AS tersedia
                 FROM jadwal j
                 LEFT JOIN operational_settings os ON os.id = 1
                 WHERE j.aktif = 1
                   AND (os.jam_buka IS NULL OR j.jam_mulai >= os.jam_buka)
                   AND (os.jam_tutup IS NULL OR j.jam_selesai <= os.jam_tutup)
                 ORDER BY j.jam_mulai ASC"
            );
            $statement->execute([
                'lapangan_id' => $fieldId,
                'tanggal' => $date,
                'tanggal_previous' => $date,
                'tanggal_end' => $date,
                'tanggal_start' => $date,
            ]);
            ApiResponse::json(true, 'Data jadwal berhasil dimuat', $statement->fetchAll());
        }

        $rows = Database::connection()->query(
            'SELECT j.id, j.jam_mulai, j.jam_selesai, 1 AS tersedia
             FROM jadwal j
             LEFT JOIN operational_settings os ON os.id = 1
             WHERE j.aktif = 1
               AND (os.jam_buka IS NULL OR j.jam_mulai >= os.jam_buka)
               AND (os.jam_tutup IS NULL OR j.jam_selesai <= os.jam_tutup)
             ORDER BY j.jam_mulai ASC'
        )->fetchAll();

        ApiResponse::json(true, 'Data jadwal berhasil dimuat', $rows);
    }
}
