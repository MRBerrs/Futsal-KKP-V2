<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\NotificationService;
use PDO;
use Throwable;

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
                        p_state.catatan_admin AS catatan_pembayaran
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
                 WHERE m.user_id = :user_id
                 ORDER BY b.tanggal_main DESC, j.jam_mulai DESC"
            );
            $statement->execute(['user_id' => $user['id']]);
            ApiResponse::json(true, 'Riwayat booking berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'PUT') {
            $input = Request::json();
            $bookingId = filter_var($input['booking_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            if ($bookingId < 1) {
                ApiResponse::json(false, 'ID booking tidak valid', null, 422);
            }
            $reasonInput = $input['alasan'] ?? 'Dibatalkan oleh customer';
            $reason = is_string($reasonInput)
                ? trim($reasonInput)
                : 'Dibatalkan oleh customer';

            $pdo = Database::connection();
            $pdo->beginTransaction();
            try {
                $statement = $pdo->prepare(
                    "SELECT b.id, b.kode_booking, b.status, b.tanggal_main
                     FROM booking b
                     INNER JOIN members m ON m.id = b.member_id
                     WHERE b.id = :booking_id AND m.user_id = :user_id
                     FOR UPDATE"
                );
                $statement->execute([
                    'booking_id' => $bookingId,
                    'user_id' => $user['id'],
                ]);
                $booking = $statement->fetch();
                if (!$booking) {
                    $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
                }
                if (in_array($booking['status'], ['selesai', 'batal'], true) ||
                    $booking['tanggal_main'] <= date('Y-m-d')) {
                    $this->rejectTransaction(
                        $pdo,
                        'Booking tidak dapat dibatalkan (sudah selesai, batal, atau hari-H)',
                        422,
                    );
                }

                $paymentStatement = $pdo->prepare(
                    "SELECT status_verifikasi FROM pembayaran
                     WHERE booking_id = :booking_id
                       AND status_verifikasi IN ('pending', 'disetujui')
                     ORDER BY (status_verifikasi = 'pending') DESC
                     LIMIT 1"
                );
                $paymentStatement->execute(['booking_id' => $bookingId]);
                $paymentStatus = $paymentStatement->fetchColumn();
                if ($paymentStatus !== false) {
                    $message = $paymentStatus === 'pending'
                        ? 'Pembayaran masih menunggu verifikasi. Hubungi Admin untuk membatalkan booking.'
                        : 'Booking sudah memiliki pembayaran. Hubungi Admin untuk mengurus pembatalan atau pengembalian dana.';
                    $this->rejectTransaction($pdo, $message, 409);
                }

                $update = $pdo->prepare(
                    "UPDATE booking SET status = 'batal', dibatalkan_pada = NOW(),
                     alasan_batal = :alasan WHERE id = :id"
                );
                $update->execute([
                    'id' => $bookingId,
                    'alasan' => $reason,
                ]);
                NotificationService::createForRoles(
                    ['admin', 'staff'],
                    'Booking dibatalkan pelanggan',
                    'Pelanggan membatalkan booking ' . $booking['kode_booking'] .
                        '. Periksa kembali jadwal lapangan.',
                    $bookingId,
                );
                $pdo->commit();
            } catch (Throwable $exception) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                throw $exception;
            }
            ApiResponse::json(true, 'Booking berhasil dibatalkan');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }

    private function rejectTransaction(PDO $pdo, string $message, int $status): never
    {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        ApiResponse::json(false, $message, null, $status);
    }
}
