<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\NotificationService;
use App\Services\OperationalSettingsService;
use PDO;

use DateTime;
use PDOException;

final class CustomerBookingController
{
    public function handle(): void
    {
        $user = AuthService::requireRole(['customer']);
        if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
            ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
        }

        $input = Request::json();
        $fieldId = (int)($input['lapangan_id'] ?? 0);
        $scheduleId = (int)($input['jadwal_id'] ?? 0);
        $date = trim((string)($input['tanggal_main'] ?? ''));
        $duration = (float)($input['durasi_jam'] ?? 1);

        $parsedDate = DateTime::createFromFormat('Y-m-d', $date);
        if ($fieldId < 1 || $scheduleId < 1 || !$parsedDate ||
            $parsedDate->format('Y-m-d') !== $date || $duration <= 0 || $duration > 4) {
            ApiResponse::json(false, 'Data booking tidak valid', null, 422);
        }

        if ($date < date('Y-m-d')) {
            ApiResponse::json(false, 'Tanggal booking tidak boleh sudah lewat', null, 422);
        }

        $memberStatement = Database::connection()->prepare('SELECT id FROM members WHERE user_id = :user_id LIMIT 1');
        $memberStatement->execute(['user_id' => $user['id']]);
        $member = $memberStatement->fetch();
        if (!$member) {
            ApiResponse::json(false, 'Profil member customer belum tersedia', null, 422);
        }

        $pdo = Database::connection();
        $pdo->beginTransaction();
        $fieldStatement = $pdo->prepare(
            "SELECT harga_per_jam FROM lapangan
             WHERE id = :id AND status = 'aktif'
             FOR UPDATE"
        );
        $fieldStatement->execute(['id' => $fieldId]);
        $field = $fieldStatement->fetch();
        if (!$field) {
            $this->rejectTransaction($pdo, 'Lapangan tidak tersedia', 422);
        }

        $slotStatement = Database::connection()->prepare(
            'SELECT id, jam_mulai, jam_selesai FROM jadwal WHERE id = :id AND aktif = 1 LIMIT 1'
        );
        $slotStatement->execute(['id' => $scheduleId]);
        $slot = $slotStatement->fetch();
        if (!$slot) {
            $this->rejectTransaction($pdo, 'Jadwal tidak tersedia', 422);
        }

        $start = new DateTime($date . ' ' . $slot['jam_mulai']);
        $end = (clone $start)->modify('+' . (int)($duration * 60) . ' minutes');
        if ($date === date('Y-m-d') && $start <= new DateTime()) {
            $this->rejectTransaction($pdo, 'Jam booking hari ini sudah lewat', 422);
        }
        $hours = OperationalSettingsService::hours();
        $beforeOpening = $hours['jam_buka'] !== null &&
            $start < new DateTime($date . ' ' . $hours['jam_buka']);
        $afterClosing = $hours['jam_tutup'] !== null &&
            $end > new DateTime($date . ' ' . $hours['jam_tutup']);
        if ($beforeOpening || $afterClosing) {
            $this->rejectTransaction($pdo, 'Durasi booking harus berada dalam jam operasional', 422);
        }
        $conflict = Database::connection()->prepare(
            "SELECT b.id
             FROM booking b
             INNER JOIN jadwal j ON j.id = b.jadwal_id
             WHERE b.lapangan_id = :lapangan
               AND b.tanggal_main IN (:tanggal, DATE_SUB(:tanggal_previous, INTERVAL 1 DAY))
               AND b.status <> 'batal'
               AND CONCAT(b.tanggal_main, ' ', j.jam_mulai) < :end_time
               AND DATE_ADD(
                   CONCAT(b.tanggal_main, ' ', j.jam_mulai),
                   INTERVAL (b.durasi_jam * 60) MINUTE
               ) > :start_time
             LIMIT 1"
        );
        $conflict->execute([
            'lapangan' => $fieldId,
            'tanggal' => $date,
            'tanggal_previous' => $date,
            'start_time' => $start->format('Y-m-d H:i:s'),
            'end_time' => $end->format('Y-m-d H:i:s'),
        ]);
        if ($conflict->fetch()) {
            $this->rejectTransaction($pdo, 'Rentang waktu lapangan tersebut sudah dipesan', 409);
        }

        $code = 'BKG-' . date('YmdHis') . random_int(10, 99);
        try {
            $statement = Database::connection()->prepare(
                "INSERT INTO booking
                 (kode_booking, member_id, lapangan_id, jadwal_id, durasi_jam,
                  tanggal_main, total_harga, status, sumber, dibuat_oleh)
                 VALUES (:kode, :member, :lapangan, :jadwal, :durasi,
                         :tanggal, :total, 'pending', 'online', :user)"
            );
            $statement->execute([
                'kode' => $code,
                'member' => $member['id'],
                'lapangan' => $fieldId,
                'jadwal' => $scheduleId,
                'durasi' => $duration,
                'tanggal' => $date,
                'total' => (float)$field['harga_per_jam'] * $duration,
                'user' => $user['id'],
            ]);
            $bookingId = (int)$pdo->lastInsertId();
        } catch (PDOException $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            if ($exception->getCode() === '23000') {
                ApiResponse::json(false, 'Slot lapangan pada tanggal tersebut sudah dipesan', null, 409);
            }
            throw $exception;
        }

        try {
            NotificationService::create(
                (int)$user['id'],
                'Booking berhasil dibuat',
                'Booking ' . $code . ' berhasil dibuat dan menunggu proses selanjutnya.',
                $bookingId,
            );
            $pdo->commit();
        } catch (\Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }

        ApiResponse::json(true, 'Booking berhasil dibuat', [
            'id' => $bookingId,
            'kode_booking' => $code,
            'total_harga' => (float)$field['harga_per_jam'] * $duration,
            'status' => 'pending',
        ]);
    }

    private function rejectTransaction(PDO $pdo, string $message, int $status): never
    {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        ApiResponse::json(false, $message, null, $status);
    }
}
