<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;

final class NotificationController
{
    public function handle(): void
    {
        $user = AuthService::currentUser();
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $pdo = Database::connection();
            $this->ensureGuidanceNotifications($pdo, (int)$user['id'], (string)$user['role']);

            if ($user['role'] === 'customer') {
                // Backfill the current state of older records too; customers can
                // see cancellations, completed bookings, and past payment results.
                $bookingUpdates = $pdo->prepare(
                    "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                     SELECT m.user_id, b.id, 'Ringkasan status booking',
                            CONCAT('Booking ', b.kode_booking, ' di ', l.nama,
                                   ' pada ', DATE_FORMAT(b.tanggal_main, '%d-%m-%Y'),
                                   ' berstatus ',
                                   CASE b.status
                                       WHEN 'pending' THEN 'menunggu konfirmasi'
                                       WHEN 'konfirmasi' THEN 'dikonfirmasi'
                                       WHEN 'batal' THEN 'dibatalkan'
                                       WHEN 'selesai' THEN 'selesai'
                                       ELSE UPPER(b.status)
                                   END, '. Status terakhir diperbarui ',
                                   DATE_FORMAT(b.updated_at, '%d-%m-%Y %H:%i'), '.')
                     FROM booking b
                     INNER JOIN members m ON m.id = b.member_id
                     INNER JOIN lapangan l ON l.id = b.lapangan_id
                     WHERE m.user_id = :user_id
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = m.user_id AND n.booking_id = b.id
                             AND n.judul = 'Ringkasan status booking'
                             AND n.pesan = CONCAT('Booking ', b.kode_booking, ' di ', l.nama,
                                                  ' pada ', DATE_FORMAT(b.tanggal_main, '%d-%m-%Y'),
                                                  ' berstatus ',
                                                  CASE b.status
                                                      WHEN 'pending' THEN 'menunggu konfirmasi'
                                                      WHEN 'konfirmasi' THEN 'dikonfirmasi'
                                                      WHEN 'batal' THEN 'dibatalkan'
                                                      WHEN 'selesai' THEN 'selesai'
                                                      ELSE UPPER(b.status)
                                                  END, '. Status terakhir diperbarui ',
                                                  DATE_FORMAT(b.updated_at, '%d-%m-%Y %H:%i'), '.')
                       )
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = m.user_id AND n.booking_id = b.id
                             AND n.judul IN ('Booking berhasil dibuat', 'Status booking diperbarui')
                             AND n.created_at >= b.updated_at
                       )
                     ORDER BY b.updated_at DESC LIMIT 20"
                );
                $bookingUpdates->execute(['user_id' => $user['id']]);

                $paymentUpdates = $pdo->prepare(
                    "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                     SELECT m.user_id, b.id, 'Ringkasan status pembayaran',
                            CONCAT('Transaksi pembayaran #', p.id, ' via ', UPPER(p.metode),
                                   ' sebesar Rp ', CAST(p.jumlah AS CHAR),
                                   ' untuk booking ', b.kode_booking, ' berstatus ',
                                   CASE p.status_verifikasi
                                       WHEN 'pending' THEN 'menunggu verifikasi'
                                       WHEN 'disetujui' THEN 'disetujui'
                                       WHEN 'ditolak' THEN 'ditolak'
                                       ELSE UPPER(p.status_verifikasi)
                                   END,
                                   CASE WHEN COALESCE(p.catatan_admin, '') = '' THEN ''
                                        ELSE CONCAT('. Catatan Admin: ', p.catatan_admin) END,
                                   '. Status terakhir diperbarui ',
                                   DATE_FORMAT(p.updated_at, '%d-%m-%Y %H:%i'), '.')
                     FROM pembayaran p
                     INNER JOIN booking b ON b.id = p.booking_id
                     INNER JOIN members m ON m.id = b.member_id
                     WHERE m.user_id = :user_id
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = m.user_id AND n.booking_id = b.id
                             AND n.judul = 'Ringkasan status pembayaran'
                             AND n.pesan = CONCAT('Transaksi pembayaran #', p.id, ' via ', UPPER(p.metode),
                                                  ' sebesar Rp ', CAST(p.jumlah AS CHAR),
                                                  ' untuk booking ', b.kode_booking, ' berstatus ',
                                                  CASE p.status_verifikasi
                                                      WHEN 'pending' THEN 'menunggu verifikasi'
                                                      WHEN 'disetujui' THEN 'disetujui'
                                                      WHEN 'ditolak' THEN 'ditolak'
                                                      ELSE UPPER(p.status_verifikasi)
                                                  END,
                                                  CASE WHEN COALESCE(p.catatan_admin, '') = '' THEN ''
                                                       ELSE CONCAT('. Catatan Admin: ', p.catatan_admin) END,
                                                  '. Status terakhir diperbarui ',
                                                  DATE_FORMAT(p.updated_at, '%d-%m-%Y %H:%i'), '.')
                       )
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = m.user_id AND n.booking_id = b.id
                             AND n.judul IN (
                                 'Pembayaran diterima',
                                 'Pembayaran dicatat Admin',
                                 'Status pembayaran diperbarui'
                             )
                             AND ABS(TIMESTAMPDIFF(SECOND, n.created_at, p.updated_at)) <= 10
                       )
                     ORDER BY p.updated_at DESC LIMIT 20"
                );
                $paymentUpdates->execute(['user_id' => $user['id']]);
            } elseif (in_array($user['role'], ['admin', 'staff'], true)) {
                $bookingUpdates = $pdo->prepare(
                    "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                     SELECT :user_id, b.id, 'Pembaruan booking',
                            CONCAT('Booking ', b.kode_booking, ' untuk ', m.nama, ' di ', l.nama,
                                   ' berstatus ', UPPER(b.status), '.')
                     FROM booking b
                     INNER JOIN members m ON m.id = b.member_id
                     INNER JOIN lapangan l ON l.id = b.lapangan_id
                     WHERE b.updated_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = :user_id_check AND n.booking_id = b.id
                             AND n.judul = 'Pembaruan booking'
                             AND n.pesan = CONCAT('Booking ', b.kode_booking, ' untuk ', m.nama, ' di ', l.nama,
                                                  ' berstatus ', UPPER(b.status), '.')
                       )
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = :user_id_event AND n.booking_id = b.id
                             AND n.judul IN ('Booking baru', 'Booking dibatalkan pelanggan')
                             AND n.created_at >= b.updated_at
                       )
                     ORDER BY b.updated_at DESC LIMIT 20"
                );
                $bookingUpdates->execute([
                    'user_id' => $user['id'],
                    'user_id_check' => $user['id'],
                    'user_id_event' => $user['id'],
                ]);

                $paymentUpdates = $pdo->prepare(
                    "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                     SELECT :user_id, b.id, 'Pembaruan pembayaran',
                            CONCAT('Pembayaran Rp ', CAST(p.jumlah AS CHAR), ' untuk booking ',
                                   b.kode_booking, ' berstatus ', UPPER(p.status_verifikasi), '.')
                     FROM pembayaran p
                     INNER JOIN booking b ON b.id = p.booking_id
                     WHERE p.updated_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = :user_id_check AND n.booking_id = b.id
                             AND n.judul = 'Pembaruan pembayaran'
                             AND n.pesan = CONCAT('Pembayaran Rp ', CAST(p.jumlah AS CHAR),
                                                  ' untuk booking ', b.kode_booking,
                                                  ' berstatus ', UPPER(p.status_verifikasi), '.')
                       )
                       AND NOT EXISTS (
                           SELECT 1 FROM notifications n
                           WHERE n.user_id = :user_id_event AND n.booking_id = b.id
                             AND n.judul = 'Pembayaran perlu diverifikasi'
                             AND n.created_at >= p.updated_at
                       )
                     ORDER BY p.updated_at DESC LIMIT 20"
                );
                $paymentUpdates->execute([
                    'user_id' => $user['id'],
                    'user_id_check' => $user['id'],
                    'user_id_event' => $user['id'],
                ]);
            }

            $reminder = Database::connection()->prepare(
                "INSERT INTO notifications (user_id, booking_id, judul, pesan)
                 SELECT m.user_id, b.id, 'Pengingat jadwal',
                        CONCAT('Booking ', b.kode_booking, ' dijadwalkan besok di ', l.nama, '.')
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 WHERE m.user_id = :user_id
                   AND b.tanggal_main = DATE_ADD(CURRENT_DATE, INTERVAL 1 DAY)
                   AND b.status NOT IN ('batal', 'selesai')
                   AND NOT EXISTS (
                       SELECT 1 FROM notifications n
                       WHERE n.booking_id = b.id AND n.user_id = m.user_id
                         AND n.judul = 'Pengingat jadwal'
                   )"
            );
            $reminder->execute(['user_id' => $user['id']]);

            $statement = Database::connection()->prepare(
                'SELECT id, booking_id, judul, pesan, dibaca, created_at
                 FROM notifications WHERE user_id = :user_id
                 ORDER BY created_at DESC LIMIT 50'
            );
            $statement->execute(['user_id' => $user['id']]);
            ApiResponse::json(true, 'Notifikasi berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'PUT') {
            $input = Request::json();
            if (($input['semua'] ?? false) === true) {
                $statement = Database::connection()->prepare(
                    'UPDATE notifications SET dibaca = 1 WHERE user_id = :user_id'
                );
                $statement->execute(['user_id' => $user['id']]);
                ApiResponse::json(true, 'Semua notifikasi ditandai sudah dibaca');
            }

            $notificationId = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            if ($notificationId < 1) {
                ApiResponse::json(false, 'ID notifikasi tidak valid', null, 422);
            }
            $statement = Database::connection()->prepare(
                'UPDATE notifications SET dibaca = 1
                 WHERE id = :id AND user_id = :user_id'
            );
            $statement->execute(['id' => $notificationId, 'user_id' => $user['id']]);
            ApiResponse::json(true, 'Notifikasi ditandai sudah dibaca');
        }

        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }

    private function ensureGuidanceNotifications(\PDO $pdo, int $userId, string $role): void
    {
        $messages = $role === 'customer'
            ? [
                [
                    'Info booking',
                    'Status booking akan diperbarui di halaman ini. Periksa tanggal, lapangan, dan status sebelum hari bermain.',
                ],
                [
                    'Info pembayaran',
                    'Selesaikan transfer atau QRIS, lalu unggah bukti pembayaran. Admin akan mengirim pemberitahuan setelah verifikasi.',
                ],
            ]
            : [
                [
                    'Pantauan booking',
                    'Perubahan booking terbaru ditampilkan di notifikasi ini agar Admin dan Staff dapat menindaklanjutinya.',
                ],
                [
                    'Pantauan pembayaran',
                    'Periksa pembayaran yang menunggu verifikasi dan tindak lanjuti bukti yang dikirim pelanggan.',
                ],
            ];

        $statement = $pdo->prepare(
            'INSERT INTO notifications (user_id, booking_id, judul, pesan)
             SELECT :user_id, NULL, :judul, :pesan
             WHERE NOT EXISTS (
                 SELECT 1 FROM notifications
                 WHERE user_id = :check_user_id AND booking_id IS NULL AND judul = :check_judul
             )'
        );
        foreach ($messages as [$title, $message]) {
            $statement->execute([
                'user_id' => $userId,
                'judul' => $title,
                'pesan' => $message,
                'check_user_id' => $userId,
                'check_judul' => $title,
            ]);
        }
    }
}
