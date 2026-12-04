<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use PDO;
use App\Services\NotificationService;
use App\Services\OperationalSettingsService;

use DateTime;
use PDOException;

final class BookingController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['admin']);
        $method = $_SERVER['REQUEST_METHOD'];

        if ($method === 'GET') {
            $statement = Database::connection()->query(
                "SELECT b.id, b.kode_booking, b.tanggal_main, b.durasi_jam,
                        b.total_harga, b.status, b.sumber,
                        m.nama AS nama_member, l.nama AS nama_lapangan,
                        j.jam_mulai, j.jam_selesai,
                        COALESCE(paid.total_dibayar, 0) AS total_dibayar,
                        COALESCE(pending.has_pending, 0) AS ada_pembayaran_pending,
                        cancellation.id AS permintaan_pembatalan_id,
                        cancellation.status AS status_pembatalan,
                        cancellation.alasan AS alasan_pembatalan,
                        cancellation.catatan_admin AS catatan_admin_pembatalan,
                        refunds.id AS refund_id,
                        refunds.jumlah AS jumlah_refund,
                        refunds.status AS status_refund
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 INNER JOIN jadwal j ON j.id = b.jadwal_id
                 LEFT JOIN (
                     SELECT booking_id, SUM(jumlah) AS total_dibayar
                     FROM pembayaran WHERE status_verifikasi = 'disetujui'
                     GROUP BY booking_id
                 ) paid ON paid.booking_id = b.id
                 LEFT JOIN (
                     SELECT booking_id, 1 AS has_pending
                     FROM pembayaran WHERE status_verifikasi = 'pending'
                     GROUP BY booking_id
                 ) pending ON pending.booking_id = b.id
                 LEFT JOIN booking_cancellation_requests cancellation ON cancellation.id = (
                     SELECT cr.id FROM booking_cancellation_requests cr
                     WHERE cr.booking_id = b.id ORDER BY cr.id DESC LIMIT 1
                 )
                 LEFT JOIN booking_refunds refunds
                    ON refunds.cancellation_request_id = cancellation.id
                 ORDER BY b.tanggal_main DESC, j.jam_mulai DESC"
            );
            ApiResponse::json(true, 'Data booking berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST') {
            $input = Request::json();
            $memberId = filter_var($input['member_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $lapanganId = filter_var($input['lapangan_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $jadwalId = filter_var($input['jadwal_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $dateInput = $input['tanggal_main'] ?? '';
            $noteInput = $input['catatan'] ?? null;
            if (!is_string($dateInput) || ($noteInput !== null && !is_string($noteInput))) {
                ApiResponse::json(false, 'Tanggal atau catatan booking tidak valid', null, 422);
            }
            $tanggal = trim($dateInput);
            $durationInput = $input['durasi_jam'] ?? 1;
            $duration = is_numeric($durationInput) ? (float)$durationInput : 0.0;

            $date = DateTime::createFromFormat('Y-m-d', $tanggal);
            if ($memberId < 1 || $lapanganId < 1 || $jadwalId < 1 ||
                !$date || $date->format('Y-m-d') !== $tanggal ||
                !in_array($duration, [1.0, 2.0, 3.0, 4.0], true) ||
                ($noteInput !== null && strlen($noteInput) > 2000)) {
                ApiResponse::json(false, 'Data booking tidak valid', null, 422);
            }

            $pdo = Database::connection();
            $pdo->beginTransaction();
            $memberStatement = $pdo->prepare(
                'SELECT id FROM members WHERE id = :id AND aktif = 1 LIMIT 1 FOR UPDATE'
            );
            $memberStatement->execute(['id' => $memberId]);
            if (!$memberStatement->fetch()) {
                $this->rejectTransaction($pdo, 'Member tidak ditemukan atau tidak aktif', 422);
            }
            $priceStatement = $pdo->prepare(
                "SELECT harga_per_jam FROM lapangan
                 WHERE id = :id AND status = 'aktif'
                 FOR UPDATE"
            );
            $priceStatement->execute(['id' => $lapanganId]);
            $field = $priceStatement->fetch();
            if (!$field) {
                $this->rejectTransaction($pdo, 'Lapangan tidak tersedia', 422);
            }

            $slotStatement = Database::connection()->prepare(
                'SELECT jam_mulai FROM jadwal WHERE id = :id AND aktif = 1 LIMIT 1'
            );
            $slotStatement->execute(['id' => $jadwalId]);
            $slot = $slotStatement->fetch();
            if (!$slot) {
                $this->rejectTransaction($pdo, 'Jadwal tidak tersedia', 422);
            }

            $start = new DateTime($tanggal . ' ' . $slot['jam_mulai']);
            $end = (clone $start)->modify('+' . (int)($duration * 60) . ' minutes');
            $hours = OperationalSettingsService::hours();
            $beforeOpening = $hours['jam_buka'] !== null &&
                $start < new DateTime($tanggal . ' ' . $hours['jam_buka']);
            $afterClosing = $hours['jam_tutup'] !== null &&
                $end > new DateTime($tanggal . ' ' . $hours['jam_tutup']);
            if ($beforeOpening || $afterClosing) {
                $this->rejectTransaction($pdo, 'Durasi booking harus berada dalam jam operasional', 422);
            }
            $conflict = Database::connection()->prepare(
                "SELECT b.id FROM booking b
                 INNER JOIN jadwal j ON j.id = b.jadwal_id
                 WHERE b.lapangan_id = :lapangan
                   AND b.tanggal_main IN (:tanggal, DATE_SUB(:tanggal_previous, INTERVAL 1 DAY))
                   AND b.status <> 'batal'
                   AND CONCAT(b.tanggal_main, ' ', j.jam_mulai) < :end_time
                   AND DATE_ADD(CONCAT(b.tanggal_main, ' ', j.jam_mulai), INTERVAL (b.durasi_jam * 60) MINUTE) > :start_time
                 LIMIT 1"
            );
            $conflict->execute([
                'lapangan' => $lapanganId,
                'tanggal' => $tanggal,
                'tanggal_previous' => $tanggal,
                'start_time' => $start->format('Y-m-d H:i:s'),
                'end_time' => $end->format('Y-m-d H:i:s'),
            ]);
            if ($conflict->fetch()) {
                $this->rejectTransaction($pdo, 'Slot lapangan pada rentang tersebut sudah dipesan', 409);
            }

            $code = 'BKG-' . date('YmdHis') . random_int(10, 99);
            try {
                $statement = Database::connection()->prepare(
                    "INSERT INTO booking
                     (kode_booking, member_id, lapangan_id, jadwal_id, durasi_jam,
                      tanggal_main, total_harga, sumber, dibuat_oleh, catatan)
                     VALUES (:kode, :member, :lapangan, :jadwal, :durasi,
                             :tanggal, :harga, 'walk_in', :user, :catatan)"
                );
                $statement->execute([
                    'kode' => $code,
                    'member' => $memberId,
                    'lapangan' => $lapanganId,
                    'jadwal' => $jadwalId,
                    'durasi' => $duration,
                    'tanggal' => $tanggal,
                    'harga' => (float)$field['harga_per_jam'] * $duration,
                    'user' => $user['id'],
                    'catatan' => $noteInput,
                ]);
                $bookingId = (int)$pdo->lastInsertId();
                $customerStatement = $pdo->prepare('SELECT user_id FROM members WHERE id = :id LIMIT 1');
                $customerStatement->execute(['id' => $memberId]);
                $customerUserId = $customerStatement->fetchColumn();
                if ($customerUserId !== false && $customerUserId !== null) {
                    NotificationService::create(
                        (int)$customerUserId,
                        'Booking berhasil dibuat',
                        'Booking ' . $code . ' berhasil dibuat oleh Admin.',
                        $bookingId,
                    );
                }
            } catch (PDOException $exception) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                if ($exception->getCode() === '23000') {
                    ApiResponse::json(false, 'Slot lapangan pada tanggal tersebut sudah dipesan', null, 409);
                }
                throw $exception;
            }

            $pdo->commit();
            ApiResponse::json(true, 'Booking berhasil dibuat', [
                'id' => $bookingId,
                'kode_booking' => $code,
                'total_harga' => (float)$field['harga_per_jam'] * $duration,
                'status' => 'pending',
            ], 201);
        }

        if ($method === 'PUT') {
            $input = Request::json();
            $id = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
            $statusInput = $input['status'] ?? '';
            $status = is_string($statusInput) ? $statusInput : '';
            $allowed = ['pending', 'konfirmasi', 'selesai', 'batal'];
            if ($id < 1 || !in_array($status, $allowed, true)) {
                ApiResponse::json(false, 'ID atau status booking tidak valid', null, 422);
            }

            $pdo = Database::connection();
            $pdo->beginTransaction();
            try {
                $currentStatement = $pdo->prepare(
                    'SELECT b.status, b.kode_booking, m.user_id
                     FROM booking b
                     INNER JOIN members m ON m.id = b.member_id
                     WHERE b.id = :id FOR UPDATE'
                );
                $currentStatement->execute(['id' => $id]);
                $currentBooking = $currentStatement->fetch(PDO::FETCH_ASSOC);
                if (!$currentBooking) {
                    $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
                }
                $currentStatus = $currentBooking['status'];
                if ($currentStatus === $status) {
                    $pdo->commit();
                    ApiResponse::json(true, 'Status booking sudah sesuai');
                }
                if (in_array($currentStatus, ['batal', 'selesai'], true)) {
                    $this->rejectTransaction(
                        $pdo,
                        'Booking yang sudah batal atau selesai tidak dapat diaktifkan kembali',
                        409,
                    );
                }

                if ($status === 'batal') {
                    $cancellationStatement = $pdo->prepare(
                        "SELECT status FROM booking_cancellation_requests
                         WHERE booking_id = :booking_id ORDER BY id DESC LIMIT 1"
                    );
                    $cancellationStatement->execute(['booking_id' => $id]);
                    if ($cancellationStatement->fetchColumn() === 'pending') {
                        $this->rejectTransaction(
                            $pdo,
                            'Proses permintaan pembatalan melalui menu Pembatalan Booking agar refund tercatat.',
                            409,
                        );
                    }
                    $paymentStatement = $pdo->prepare(
                        "SELECT status_verifikasi FROM pembayaran
                         WHERE booking_id = :booking_id
                           AND status_verifikasi IN ('pending', 'disetujui')
                         ORDER BY (status_verifikasi = 'pending') DESC
                         LIMIT 1"
                    );
                    $paymentStatement->execute(['booking_id' => $id]);
                    $paymentStatus = $paymentStatement->fetchColumn();
                    if ($paymentStatus !== false) {
                        $message = $paymentStatus === 'pending'
                            ? 'Pembayaran masih menunggu verifikasi. Tolak atau proses pembayaran terlebih dahulu.'
                            : 'Booking sudah memiliki pembayaran. Proses pengembalian dana sebelum membatalkan.';
                        $this->rejectTransaction($pdo, $message, 409);
                    }

                    $pdo->prepare(
                        "UPDATE booking SET status = 'batal', dibatalkan_pada = NOW()
                         WHERE id = :id"
                    )->execute(['id' => $id]);
                } else {
                    $pdo->prepare(
                        'UPDATE booking SET status = :status WHERE id = :id'
                    )->execute(['id' => $id, 'status' => $status]);
                }
                if ($currentBooking['user_id'] !== null) {
                    NotificationService::create(
                        (int)$currentBooking['user_id'],
                        'Status booking diperbarui',
                        'Status booking ' . $currentBooking['kode_booking'] .
                            ' telah diperbarui menjadi ' . strtoupper($status) . ' oleh Admin.',
                        $id,
                    );
                }
                $pdo->commit();
            } catch (\Throwable $exception) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                throw $exception;
            }
            ApiResponse::json(true, 'Status booking berhasil diperbarui');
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
