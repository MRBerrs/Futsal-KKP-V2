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

final class CustomerBookingsController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['customer']);
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->prepare(
                "SELECT b.id, b.kode_booking, b.tanggal_main, b.durasi_jam,
                        b.total_harga, b.status, b.sumber,
                        l.nama AS nama_lapangan, l.foto,
                        j.jam_mulai, j.jam_selesai,
                        COALESCE(p_sum.total_bayar, 0) AS total_dibayar,
                        CASE
                            WHEN COALESCE(p_sum.total_bayar, 0) >= b.total_harga THEN 'lunas'
                            WHEN COALESCE(p_sum.total_bayar, 0) > 0 THEN 'dp'
                            ELSE 'belum_bayar'
                        END AS status_pembayaran,
                        p_last.status_verifikasi
                 FROM booking b
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 INNER JOIN jadwal j ON j.id = b.jadwal_id
                 INNER JOIN members m ON m.id = b.member_id
                 LEFT JOIN (
                     SELECT booking_id, SUM(jumlah) AS total_bayar
                     FROM pembayaran
                     WHERE status_verifikasi = 'disetujui'
                     GROUP BY booking_id
                 ) p_sum ON p_sum.booking_id = b.id
                 LEFT JOIN pembayaran p_last ON p_last.id = (
                     SELECT p2.id FROM pembayaran p2
                     WHERE p2.booking_id = b.id
                     ORDER BY p2.id DESC LIMIT 1
                 )
                 WHERE m.user_id = :user_id
                 ORDER BY b.tanggal_main DESC, j.jam_mulai DESC"
            );
            $statement->execute(['user_id' => $user['id']]);
            ApiResponse::json(true, 'Riwayat booking berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'PUT') {
            $input = Request::json();
            $bookingId = (int)($input['booking_id'] ?? 0);
            $statement = Database::connection()->prepare(
                "SELECT b.id, b.status, b.tanggal_main
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 WHERE b.id = :booking_id AND m.user_id = :user_id"
            );
            $statement->execute(['booking_id' => $bookingId, 'user_id' => $user['id']]);
            $booking = $statement->fetch();
            if (!$booking) {
                ApiResponse::json(false, 'Booking tidak ditemukan', null, 404);
            }
            if (in_array($booking['status'], ['selesai', 'batal'], true) || $booking['tanggal_main'] <= date('Y-m-d')) {
                ApiResponse::json(false, 'Booking tidak dapat dibatalkan (sudah selesai, batal, atau hari-H)', null, 422);
            }

            $update = Database::connection()->prepare(
                "UPDATE booking SET status = 'batal', dibatalkan_pada = NOW(),
                 alasan_batal = :alasan WHERE id = :id"
            );
            $update->execute([
                'id' => $bookingId,
                'alasan' => trim((string)($input['alasan'] ?? 'Dibatalkan oleh customer')),
            ]);
            ApiResponse::json(true, 'Booking berhasil dibatalkan');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
