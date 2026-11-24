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

final class TodayScheduleController
{
    public function handle(): void
    {
        AuthService::requireRole(['admin', 'staff']);
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $today = date('Y-m-d');
        $statement = Database::connection()->prepare(
            "SELECT l.id AS lapangan_id, l.nama AS nama_lapangan,
                    l.harga_per_jam, j.id AS jadwal_id,
                    j.jam_mulai, j.jam_selesai,
                    b.id AS booking_id, b.kode_booking,
                    b.status AS status_booking,
                    CASE WHEN b.id IS NULL THEN 'tersedia' ELSE 'terpesan' END AS status_jadwal
             FROM lapangan l
             CROSS JOIN jadwal j
             LEFT JOIN operational_settings os ON os.id = 1
             LEFT JOIN booking b ON b.lapangan_id = l.id
                  AND b.tanggal_main IN (:tanggal, DATE_SUB(:tanggal_previous, INTERVAL 1 DAY))
                  AND b.status <> 'batal'
                  AND b.id = (
                      SELECT b2.id
                      FROM booking b2
                      INNER JOIN jadwal j2 ON j2.id = b2.jadwal_id
                      WHERE b2.lapangan_id = l.id
                        AND b2.tanggal_main IN (:tanggal2, DATE_SUB(:tanggal2_previous, INTERVAL 1 DAY))
                        AND b2.status <> 'batal'
                        AND CONCAT(b2.tanggal_main, ' ', j2.jam_mulai) < CONCAT(:tanggal3, ' ', j.jam_selesai)
                        AND DATE_ADD(CONCAT(b2.tanggal_main, ' ', j2.jam_mulai), INTERVAL (b2.durasi_jam * 60) MINUTE) > CONCAT(:tanggal4, ' ', j.jam_mulai)
                      LIMIT 1
                  )
             WHERE l.status = 'aktif' AND j.aktif = 1
               AND (os.jam_buka IS NULL OR j.jam_mulai >= os.jam_buka)
               AND (os.jam_tutup IS NULL OR j.jam_selesai <= os.jam_tutup)
             ORDER BY j.jam_mulai ASC, l.nama ASC"
        );
        $statement->execute([
            'tanggal' => $today,
            'tanggal_previous' => $today,
            'tanggal2' => $today,
            'tanggal2_previous' => $today,
            'tanggal3' => $today,
            'tanggal4' => $today,
        ]);

        ApiResponse::json(true, 'Jadwal hari ini berhasil dimuat', [
            'tanggal' => $today,
            'jadwal' => $statement->fetchAll(),
        ]);
    }
}
