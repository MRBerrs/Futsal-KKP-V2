<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;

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
                        p_state.status_verifikasi,
                        p_state.catatan_admin AS catatan_pembayaran,
                        cancellation.status AS status_pembatalan,
                        cancellation.alasan AS alasan_pembatalan,
                        cancellation.catatan_admin AS catatan_admin_pembatalan,
                        refunds.status AS status_refund,
                        refunds.jumlah AS jumlah_refund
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
                 LEFT JOIN pembayaran p_state ON p_state.id = (
                     SELECT p2.id FROM pembayaran p2
                     WHERE p2.booking_id = b.id
                     ORDER BY (p2.status_verifikasi = 'pending') DESC,
                              p2.updated_at DESC, p2.id DESC LIMIT 1
                 )
                 LEFT JOIN booking_cancellation_requests cancellation ON cancellation.id = (
                     SELECT cr.id FROM booking_cancellation_requests cr
                     WHERE cr.booking_id = b.id ORDER BY cr.id DESC LIMIT 1
                 )
                 LEFT JOIN booking_refunds refunds
                    ON refunds.cancellation_request_id = cancellation.id
                 WHERE m.user_id = :user_id
                 ORDER BY b.tanggal_main DESC, j.jam_mulai DESC"
            );
            $statement->execute(['user_id' => $user['id']]);
            ApiResponse::json(true, 'Riwayat booking berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'PUT') {
            ApiResponse::json(
                false,
                'Pembatalan sekarang harus diajukan dan menunggu persetujuan Admin. Gunakan versi aplikasi terbaru.',
                null,
                410,
            );
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }
}
