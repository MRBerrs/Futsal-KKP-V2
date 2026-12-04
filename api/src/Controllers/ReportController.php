<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use DateTime;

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
        if (!is_string($from) || !is_string($to) ||
            strlen($from) !== 10 || strlen($to) !== 10) {
            ApiResponse::json(false, 'Periode laporan tidak valid', null, 422);
        }
        $fromDate = DateTime::createFromFormat('!Y-m-d', $from);
        $toDate = DateTime::createFromFormat('!Y-m-d', $to);
        if (!$fromDate || !$toDate || $fromDate->format('Y-m-d') !== $from ||
            $toDate->format('Y-m-d') !== $to || $from > $to ||
            $fromDate->diff($toDate)->days > 3660) {
            ApiResponse::json(false, 'Periode laporan tidak valid atau melebihi 10 tahun', null, 422);
        }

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
             WHERE p.created_at >= :dari AND
                   p.created_at < DATE_ADD(:sampai, INTERVAL 1 DAY)
               AND p.status_verifikasi = 'disetujui'"
        );
        $paymentStatement->execute(['dari' => $from, 'sampai' => $to]);
        $payment = $paymentStatement->fetch();

        $refundStatement = Database::connection()->prepare(
            "SELECT COALESCE(SUM(jumlah), 0) AS total_pengembalian
             FROM booking_refunds
             WHERE status = 'dikembalikan'
               AND dikembalikan_pada >= :dari
               AND dikembalikan_pada < DATE_ADD(:sampai, INTERVAL 1 DAY)"
        );
        $refundStatement->execute(['dari' => $from, 'sampai' => $to]);
        $payment['total_pengembalian'] = $refundStatement->fetchColumn() ?: 0;
        $payment['pendapatan_bersih'] = (float)$payment['total_pembayaran'] -
            (float)$payment['total_pengembalian'];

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
