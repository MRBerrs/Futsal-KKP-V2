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

final class ReportController
{
    public function handle(): void
    {
        AuthService::requireRole(['admin']);
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $from = $_GET['dari'] ?? date('Y-m-01');
        $to = $_GET['sampai'] ?? date('Y-m-d');

        $bookingStatement = Database::connection()->prepare(
            "SELECT COUNT(*) AS total_booking,
                    COALESCE(SUM(total_harga), 0) AS nilai_booking
             FROM booking
             WHERE tanggal_main BETWEEN :dari AND :sampai
               AND status <> 'batal'"
        );
        $bookingStatement->execute(['dari' => $from, 'sampai' => $to]);
        $booking = $bookingStatement->fetch();

        $paymentStatement = Database::connection()->prepare(
            "SELECT COUNT(*) AS total_transaksi,
                    COALESCE(SUM(jumlah), 0) AS total_pembayaran
             FROM pembayaran p INNER JOIN booking b ON b.id = p.booking_id
             WHERE DATE(p.created_at) BETWEEN :dari AND :sampai
               AND p.status_verifikasi = 'disetujui'"
        );
        $paymentStatement->execute(['dari' => $from, 'sampai' => $to]);
        $payment = $paymentStatement->fetch();

        $fieldStatement = Database::connection()->prepare(
            "SELECT l.id, l.nama, COUNT(b.id) AS total_booking,
                    COALESCE(SUM(b.durasi_jam), 0) AS total_jam
             FROM lapangan l
             LEFT JOIN booking b ON b.lapangan_id = l.id
                AND b.tanggal_main BETWEEN :dari AND :sampai
                AND b.status <> 'batal'
             LEFT JOIN jadwal j ON j.id = b.jadwal_id
             GROUP BY l.id, l.nama
             ORDER BY total_booking DESC, total_jam DESC, l.nama ASC"
        );
        $fieldStatement->execute(['dari' => $from, 'sampai' => $to]);
        $mostUsedFields = $fieldStatement->fetchAll();

        ApiResponse::json(true, 'Laporan berhasil dimuat', [
            'periode' => ['dari' => $from, 'sampai' => $to],
            'booking' => $booking,
            'pembayaran' => $payment,
            'lapangan_paling_digunakan' => $mostUsedFields,
        ]);
    }
}
