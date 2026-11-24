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
                'SELECT b.id, b.kode_booking, b.tanggal_main, b.durasi_jam,
                        b.total_harga, b.status, b.sumber,
                        m.nama AS nama_member, l.nama AS nama_lapangan,
                        j.jam_mulai, j.jam_selesai
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 INNER JOIN lapangan l ON l.id = b.lapangan_id
                 INNER JOIN jadwal j ON j.id = b.jadwal_id
                 ORDER BY b.tanggal_main DESC, j.jam_mulai DESC'
            );
            ApiResponse::json(true, 'Data booking berhasil dimuat', $statement->fetchAll());
        }

        if ($method === 'POST') {
            $input = Request::json();
            $memberId = (int)($input['member_id'] ?? 0);
            $lapanganId = (int)($input['lapangan_id'] ?? 0);
            $jadwalId = (int)($input['jadwal_id'] ?? 0);
            $tanggal = trim((string)($input['tanggal_main'] ?? ''));
            $duration = (float)($input['durasi_jam'] ?? 1);

            $date = DateTime::createFromFormat('Y-m-d', $tanggal);
            if ($memberId < 1 || $lapanganId < 1 || $jadwalId < 1 ||
                !$date || $date->format('Y-m-d') !== $tanggal || $duration <= 0 || $duration > 4) {
                ApiResponse::json(false, 'Data booking tidak valid', null, 422);
            }

            $pdo = Database::connection();
            $pdo->beginTransaction();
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
                    'catatan' => $input['catatan'] ?? null,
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
            $id = (int)($input['id'] ?? 0);
            $status = (string)($input['status'] ?? '');
            $allowed = ['pending', 'konfirmasi', 'selesai', 'batal'];
            if ($id < 1 || !in_array($status, $allowed, true)) {
                ApiResponse::json(false, 'ID atau status booking tidak valid', null, 422);
            }

            if ($status === 'batal') {
                $statement = Database::connection()->prepare(
                    "UPDATE booking SET status = 'batal', dibatalkan_pada = NOW() WHERE id = :id"
                );
                $statement->execute(['id' => $id]);
            } else {
                $statement = Database::connection()->prepare('UPDATE booking SET status = :status WHERE id = :id');
                $statement->execute(['id' => $id, 'status' => $status]);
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
