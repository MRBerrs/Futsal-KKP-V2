<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use DateTime;

final class ReportDetailController
{
    public function handle(): void
    {
        AuthService::requireRole(['admin']);
        if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $from = $_GET['dari'] ?? date('Y-m-01');
        $to = $_GET['sampai'] ?? date('Y-m-d');
        $type = $_GET['jenis'] ?? 'booking';

        if (!is_string($from) || !is_string($to) || !is_string($type) ||
            strlen($from) !== 10 || strlen($to) !== 10) {
            ApiResponse::json(false, 'Periode laporan tidak valid', null, 422);
        }
        $fromDate = DateTime::createFromFormat('!Y-m-d', $from);
        $toDate = DateTime::createFromFormat('!Y-m-d', $to);
        if (!$fromDate || !$toDate || $fromDate->format('Y-m-d') !== $from ||
            $toDate->format('Y-m-d') !== $to || $from > $to ||
            $fromDate->diff($toDate)->days > 3660) {
            ApiResponse::json(false, 'Periode laporan tidak valid', null, 422);
        }

        if ($type === 'booking') {
            $statement = Database::connection()->prepare(
                'SELECT b.kode_booking, m.nama AS nama_member, l.nama AS nama_lapangan,
                        b.tanggal_main, j.jam_mulai, j.jam_selesai,
                        b.durasi_jam, b.total_harga, b.status, b.sumber
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 INNER JOIN jadwal j ON j.id = b.jadwal_id
                 WHERE b.tanggal_main BETWEEN :dari AND :sampai
                 ORDER BY b.tanggal_main DESC, j.jam_mulai ASC'
            );
            $statement->execute(['dari' => $from, 'sampai' => $to]);
            ApiResponse::json(true, 'Laporan booking berhasil dimuat', $statement->fetchAll());
        }

        if ($type === 'pendapatan') {
            $statement = Database::connection()->prepare(
                "SELECT l.nama AS nama_lapangan,
                        COUNT(DISTINCT b.id) AS total_booking,
                        COALESCE(SUM(p.total_disetujui), 0) AS total_pembayaran,
                        COALESCE(SUM(r.total_refund), 0) AS total_pengembalian,
                        COALESCE(SUM(p.total_disetujui), 0) -
                          COALESCE(SUM(r.total_refund), 0) AS total_pendapatan
                 FROM lapangan l
                 LEFT JOIN booking b ON b.lapangan_id = l.id
                    AND b.tanggal_main BETWEEN :dari AND :sampai
                    AND b.status <> 'batal'
                 LEFT JOIN (
                     SELECT booking_id, SUM(jumlah) AS total_disetujui
                     FROM pembayaran
                     WHERE status_verifikasi = 'disetujui'
                     GROUP BY booking_id
                 ) p ON p.booking_id = b.id
                 LEFT JOIN (
                     SELECT cr.booking_id, SUM(r.jumlah) AS total_refund
                     FROM booking_refunds r
                     INNER JOIN booking_cancellation_requests cr
                        ON cr.id = r.cancellation_request_id
                     WHERE r.status = 'dikembalikan'
                     GROUP BY cr.booking_id
                 ) r ON r.booking_id = b.id
                 GROUP BY l.id, l.nama
                 ORDER BY total_pendapatan DESC, l.nama ASC"
            );
            $statement->execute(['dari' => $from, 'sampai' => $to]);
            ApiResponse::json(true, 'Laporan pendapatan berhasil dimuat', $statement->fetchAll());
        }

        if ($type === 'pelanggan') {
            $statement = Database::connection()->prepare(
                "SELECT u.id, u.username, u.nama, u.no_telepon, u.created_at,
                        COUNT(b.id) AS total_booking
                 FROM users u
                 LEFT JOIN members m ON m.user_id = u.id
                 LEFT JOIN booking b ON b.member_id = m.id
                    AND b.tanggal_main BETWEEN :dari AND :sampai
                 WHERE u.role = 'customer'
                 GROUP BY u.id, u.username, u.nama, u.no_telepon, u.created_at
                 ORDER BY total_booking DESC, u.nama ASC"
            );
            $statement->execute(['dari' => $from, 'sampai' => $to]);
            ApiResponse::json(true, 'Laporan pelanggan berhasil dimuat', $statement->fetchAll());
        }

        if ($type === 'lapangan') {
            $statement = Database::connection()->prepare(
                "SELECT l.kode, l.nama, l.harga_per_jam,
                        COUNT(b.id) AS total_booking,
                        COALESCE(SUM(b.durasi_jam), 0) AS total_jam_terpakai
                 FROM lapangan l
                 LEFT JOIN booking b ON b.lapangan_id = l.id
                    AND b.tanggal_main BETWEEN :dari AND :sampai
                    AND b.status <> 'batal'
                 GROUP BY l.id, l.kode, l.nama, l.harga_per_jam
                 ORDER BY total_jam_terpakai DESC, l.nama ASC"
            );
            $statement->execute(['dari' => $from, 'sampai' => $to]);
            ApiResponse::json(true, 'Laporan lapangan berhasil dimuat', $statement->fetchAll());
        }

        if ($type === 'pembayaran') {
            $statement = Database::connection()->prepare(
                'SELECT p.id, b.kode_booking, m.nama AS nama_member,
                        p.jumlah, p.metode, p.status, p.status_verifikasi,
                        p.bukti_pembayaran, p.dibayar_pada, p.created_at
                 FROM pembayaran p
                 INNER JOIN booking b ON b.id = p.booking_id
                 INNER JOIN members m ON m.id = b.member_id
                 WHERE p.created_at >= :dari AND
                       p.created_at < DATE_ADD(:sampai, INTERVAL 1 DAY)
                 ORDER BY p.created_at DESC'
            );
            $statement->execute(['dari' => $from, 'sampai' => $to]);
            ApiResponse::json(true, 'Laporan pembayaran berhasil dimuat', $statement->fetchAll());
        }

        ApiResponse::json(false, 'Jenis laporan tidak dikenali', null, 422);
    }
}
