<?php
declare(strict_types=1);

namespace App\Controllers;

use App\Auth\AuthService;
use App\Core\ApiResponse;
use App\Core\Database;
use App\Core\Request;
use App\Services\BookingCancellationPolicy;
use App\Services\NotificationService;
use DateTimeImmutable;
use DateTimeZone;
use PDO;
use Throwable;

final class BookingCancellationController
{
    public function handle(): void
    {
        $method = $_SERVER['REQUEST_METHOD'] ?? '';
        if ($method === 'POST') {
            $this->requestCancellation();
        }
        if ($method === 'GET') {
            $this->listRequests();
        }
        if ($method === 'PUT') {
            $this->processRequest();
        }
        ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
    }

    private function requestCancellation(): never
    {
        $user = AuthService::requireRole(['customer']);
        $input = Request::json();
        $bookingId = filter_var($input['booking_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
        $reasonInput = $input['alasan'] ?? '';
        $reason = is_string($reasonInput) ? trim($reasonInput) : '';
        $bankInput = $input['bank_tujuan'] ?? null;
        $accountNameInput = $input['nama_pemilik_rekening'] ?? null;
        $accountNumberInput = $input['nomor_rekening'] ?? null;

        if ($bookingId < 1 || !is_string($reasonInput) || $reason === '' ||
            strlen($reason) > 1000 ||
            ($bankInput !== null && !is_string($bankInput)) ||
            ($accountNameInput !== null && !is_string($accountNameInput)) ||
            ($accountNumberInput !== null && !is_string($accountNumberInput))) {
            ApiResponse::json(false, 'Data pembatalan tidak valid', null, 422);
        }
        $bank = is_string($bankInput) ? trim($bankInput) : '';
        $accountName = is_string($accountNameInput) ? trim($accountNameInput) : '';
        $accountNumber = is_string($accountNumberInput) ? trim($accountNumberInput) : '';
        if (strlen($bank) > 100 || strlen($accountName) > 150 || strlen($accountNumber) > 64) {
            ApiResponse::json(false, 'Data rekening terlalu panjang', null, 422);
        }

        $pdo = Database::connection();
        $pdo->beginTransaction();
        try {
            $bookingStatement = $pdo->prepare(
                'SELECT b.id, b.kode_booking, b.tanggal_main, b.status
                 FROM booking b
                 INNER JOIN members m ON m.id = b.member_id
                 WHERE b.id = :booking_id AND m.user_id = :user_id
                 FOR UPDATE'
            );
            $bookingStatement->execute([
                'booking_id' => $bookingId,
                'user_id' => $user['id'],
            ]);
            $booking = $bookingStatement->fetch(PDO::FETCH_ASSOC);
            if (!$booking) {
                $this->rejectTransaction($pdo, 'Booking tidak ditemukan', 404);
            }

            $latestStatement = $pdo->prepare(
                'SELECT id, status FROM booking_cancellation_requests
                 WHERE booking_id = :booking_id ORDER BY id DESC LIMIT 1 FOR UPDATE'
            );
            $latestStatement->execute(['booking_id' => $bookingId]);
            $latestRequest = $latestStatement->fetch(PDO::FETCH_ASSOC);
            $latestStatus = $latestRequest ? (string)$latestRequest['status'] : null;
            $today = new DateTimeImmutable('today', new DateTimeZone('Asia/Jakarta'));
            if (!BookingCancellationPolicy::canRequest(
                (string)$booking['status'],
                (string)$booking['tanggal_main'],
                $latestStatus,
                $today,
            )) {
                $this->rejectTransaction(
                    $pdo,
                    'Booking tidak dapat diajukan untuk pembatalan pada status atau tanggal ini',
                    409,
                );
            }

            $paymentSummary = $pdo->prepare(
                "SELECT COALESCE(SUM(CASE WHEN status_verifikasi = 'disetujui' THEN jumlah ELSE 0 END), 0) AS total_disetujui,
                        SUM(status_verifikasi = 'pending') AS pembayaran_pending
                 FROM pembayaran WHERE booking_id = :booking_id"
            );
            $paymentSummary->execute(['booking_id' => $bookingId]);
            $payments = $paymentSummary->fetch(PDO::FETCH_ASSOC) ?: [];
            $hasMoneyToReturn = (float)($payments['total_disetujui'] ?? 0) > 0;
            $hasUnverifiedPayment = (int)($payments['pembayaran_pending'] ?? 0) > 0;
            if (($hasMoneyToReturn || $hasUnverifiedPayment) &&
                ($bank === '' || $accountName === '' || $accountNumber === '')) {
                $this->rejectTransaction(
                    $pdo,
                    'Isi bank tujuan, nama pemilik, dan nomor rekening untuk proses pengembalian dana',
                    422,
                );
            }

            $insert = $pdo->prepare(
                'INSERT INTO booking_cancellation_requests
                 (booking_id, user_id, alasan, bank_tujuan, nama_pemilik_rekening, nomor_rekening)
                 VALUES (:booking_id, :user_id, :alasan, :bank, :account_name, :account_number)'
            );
            $insert->execute([
                'booking_id' => $bookingId,
                'user_id' => $user['id'],
                'alasan' => $reason,
                'bank' => $bank !== '' ? $bank : null,
                'account_name' => $accountName !== '' ? $accountName : null,
                'account_number' => $accountNumber !== '' ? $accountNumber : null,
            ]);
            $requestId = (int)$pdo->lastInsertId();
            NotificationService::create(
                (int)$user['id'],
                'Permintaan pembatalan diterima',
                'Permintaan pembatalan booking ' . $booking['kode_booking'] .
                    ' sedang menunggu pemeriksaan Admin. Booking tetap aktif sampai diputuskan.',
                $bookingId,
            );
            NotificationService::createForRoles(
                ['admin'],
                'Permintaan pembatalan booking',
                'Pelanggan mengajukan pembatalan booking ' . $booking['kode_booking'] . '.',
                $bookingId,
            );
            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }

        ApiResponse::json(true, 'Permintaan pembatalan dikirim dan menunggu persetujuan Admin', [
            'id' => $requestId,
            'status_pembatalan' => 'pending',
        ], 201);
    }

    private function listRequests(): never
    {
        AuthService::requireRole(['admin']);
        $statement = Database::connection()->query(
            "SELECT cr.id, cr.booking_id, cr.user_id, cr.alasan, cr.status AS status_pembatalan,
                    cr.bank_tujuan, cr.nama_pemilik_rekening, cr.nomor_rekening,
                    cr.catatan_admin, cr.diajukan_pada, cr.diproses_pada,
                    b.kode_booking, b.tanggal_main, b.status AS status_booking,
                    b.total_harga, m.nama AS nama_member, l.nama AS nama_lapangan,
                    j.jam_mulai, j.jam_selesai,
                    COALESCE(pay.total_disetujui, 0) AS total_dibayar,
                    COALESCE(pay.pembayaran_pending, 0) AS pembayaran_pending,
                    r.id AS refund_id, r.jumlah AS jumlah_refund,
                    r.status AS status_refund, r.nomor_referensi,
                    r.dikembalikan_pada
             FROM booking_cancellation_requests cr
             INNER JOIN booking b ON b.id = cr.booking_id
             INNER JOIN members m ON m.id = b.member_id
             INNER JOIN lapangan l ON l.id = b.lapangan_id
             INNER JOIN jadwal j ON j.id = b.jadwal_id
             LEFT JOIN (
                 SELECT booking_id,
                        SUM(CASE WHEN status_verifikasi = 'disetujui' THEN jumlah ELSE 0 END) AS total_disetujui,
                        SUM(status_verifikasi = 'pending') AS pembayaran_pending
                 FROM pembayaran GROUP BY booking_id
             ) pay ON pay.booking_id = b.id
             LEFT JOIN booking_refunds r ON r.cancellation_request_id = cr.id
             ORDER BY (cr.status = 'pending') DESC,
                      (r.status = 'menunggu') DESC, cr.id DESC"
        );
        ApiResponse::json(true, 'Permintaan pembatalan berhasil dimuat', $statement->fetchAll(PDO::FETCH_ASSOC));
    }

    private function processRequest(): never
    {
        $admin = AuthService::requireRole(['admin']);
        $input = Request::json();
        $requestId = filter_var($input['permintaan_id'] ?? null, FILTER_VALIDATE_INT) ?: 0;
        $actionInput = $input['aksi'] ?? null;
        $action = is_string($actionInput) ? trim($actionInput) : '';
        $noteInput = $input['catatan_admin'] ?? '';
        $note = is_string($noteInput) ? trim($noteInput) : '';
        $referenceInput = $input['nomor_referensi'] ?? null;
        $reference = is_string($referenceInput) ? trim($referenceInput) : '';
        if ($requestId < 1 || !in_array($action, ['setujui', 'tolak', 'refund_selesai'], true) ||
            !is_string($noteInput) || strlen($note) > 1000 ||
            ($referenceInput !== null && !is_string($referenceInput)) || strlen($reference) > 120) {
            ApiResponse::json(false, 'Data keputusan pembatalan tidak valid', null, 422);
        }
        if ($action === 'tolak' && $note === '') {
            ApiResponse::json(false, 'Alasan penolakan wajib diisi', null, 422);
        }
        if ($action === 'refund_selesai' && $reference === '') {
            ApiResponse::json(false, 'Nomor referensi transfer refund wajib diisi', null, 422);
        }

        $pdo = Database::connection();
        $pdo->beginTransaction();
        try {
            $statement = $pdo->prepare(
                'SELECT cr.id, cr.booking_id, cr.user_id, cr.alasan, cr.status,
                        b.status AS status_booking, b.kode_booking
                 FROM booking_cancellation_requests cr
                 INNER JOIN booking b ON b.id = cr.booking_id
                 WHERE cr.id = :id FOR UPDATE'
            );
            $statement->execute(['id' => $requestId]);
            $request = $statement->fetch(PDO::FETCH_ASSOC);
            if (!$request) {
                $this->rejectTransaction($pdo, 'Permintaan pembatalan tidak ditemukan', 404);
            }
            if ($action === 'refund_selesai') {
                $this->completeRefund($pdo, $request, $admin, $reference, $note);
            } else {
                if ($request['status'] !== 'pending') {
                    $this->rejectTransaction($pdo, 'Permintaan pembatalan sudah diproses', 409);
                }
                if ($action === 'tolak') {
                    $pdo->prepare(
                        "UPDATE booking_cancellation_requests
                         SET status = 'ditolak', catatan_admin = :note,
                             diproses_pada = NOW(), diproses_oleh = :admin
                         WHERE id = :id"
                    )->execute(['note' => $note, 'admin' => $admin['id'], 'id' => $requestId]);
                    NotificationService::create(
                        (int)$request['user_id'],
                        'Permintaan pembatalan ditolak',
                        'Permintaan pembatalan booking ' . $request['kode_booking'] .
                            ' ditolak Admin. Alasan: ' . $note . ' Booking tetap aktif.',
                        (int)$request['booking_id'],
                    );
                    $message = 'Permintaan pembatalan ditolak';
                } else {
                    if (!BookingCancellationPolicy::canApprove($this->pendingPaymentCount($pdo, (int)$request['booking_id']))) {
                        $this->rejectTransaction(
                            $pdo,
                            'Selesaikan verifikasi bukti pembayaran sebelum menyetujui pembatalan',
                            409,
                        );
                    }
                    if (!in_array($request['status_booking'], ['pending', 'konfirmasi'], true)) {
                        $this->rejectTransaction($pdo, 'Status booking sudah tidak dapat dibatalkan', 409);
                    }

                    $approvedAmount = $this->approvedPaymentAmount($pdo, (int)$request['booking_id']);
                    $pdo->prepare(
                        "UPDATE booking SET status = 'batal', dibatalkan_pada = NOW(),
                         alasan_batal = :reason WHERE id = :id"
                    )->execute([
                        'reason' => $request['alasan'],
                        'id' => $request['booking_id'],
                    ]);
                    $pdo->prepare(
                        "UPDATE booking_cancellation_requests
                         SET status = 'disetujui', catatan_admin = :note,
                             diproses_pada = NOW(), diproses_oleh = :admin
                         WHERE id = :id"
                    )->execute(['note' => $note ?: null, 'admin' => $admin['id'], 'id' => $requestId]);
                    if (BookingCancellationPolicy::refundStatus($approvedAmount) === 'menunggu') {
                        $pdo->prepare(
                            "INSERT INTO booking_refunds (cancellation_request_id, jumlah)
                             VALUES (:request_id, :amount)"
                        )->execute(['request_id' => $requestId, 'amount' => $approvedAmount]);
                        $refundMessage = 'Refund sebesar Rp ' . number_format($approvedAmount, 0, ',', '.') .
                            ' sedang menunggu transfer manual Admin.';
                    } else {
                        $refundMessage = 'Tidak ada pembayaran terverifikasi yang perlu dikembalikan.';
                    }
                    NotificationService::create(
                        (int)$request['user_id'],
                        'Pembatalan booking disetujui',
                        'Pembatalan booking ' . $request['kode_booking'] . ' disetujui Admin. ' . $refundMessage,
                        (int)$request['booking_id'],
                    );
                    $message = 'Pembatalan disetujui';
                }
            }
            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }

        ApiResponse::json(true, $message);
    }

    private function completeRefund(PDO $pdo, array $request, array $admin, string $reference, string $note): void
    {
        if ($request['status'] !== 'disetujui') {
            $this->rejectTransaction($pdo, 'Pembatalan belum disetujui', 409);
        }
        $refundStatement = $pdo->prepare(
            "SELECT id, jumlah, status FROM booking_refunds
             WHERE cancellation_request_id = :request_id FOR UPDATE"
        );
        $refundStatement->execute(['request_id' => $request['id']]);
        $refund = $refundStatement->fetch(PDO::FETCH_ASSOC);
        if (!$refund || $refund['status'] !== 'menunggu') {
            $this->rejectTransaction($pdo, 'Refund tidak ada atau sudah selesai diproses', 409);
        }
        $pdo->prepare(
            "UPDATE booking_refunds
             SET status = 'dikembalikan', nomor_referensi = :reference,
                 catatan_admin = :note, dikembalikan_pada = NOW(), diproses_oleh = :admin
             WHERE id = :id"
        )->execute([
            'reference' => $reference,
            'note' => $note ?: null,
            'admin' => $admin['id'],
            'id' => $refund['id'],
        ]);
        NotificationService::create(
            (int)$request['user_id'],
            'Refund booking dikirim',
            'Refund booking ' . $request['kode_booking'] . ' sebesar Rp ' .
                number_format((float)$refund['jumlah'], 0, ',', '.') .
                ' telah ditransfer oleh Admin. Referensi: ' . $reference,
            (int)$request['booking_id'],
        );
    }

    private function pendingPaymentCount(PDO $pdo, int $bookingId): int
    {
        $statement = $pdo->prepare(
            "SELECT COUNT(*) FROM pembayaran
             WHERE booking_id = :booking_id AND status_verifikasi = 'pending'"
        );
        $statement->execute(['booking_id' => $bookingId]);
        return (int)$statement->fetchColumn();
    }

    private function approvedPaymentAmount(PDO $pdo, int $bookingId): float
    {
        $statement = $pdo->prepare(
            "SELECT COALESCE(SUM(jumlah), 0) FROM pembayaran
             WHERE booking_id = :booking_id AND status_verifikasi = 'disetujui'"
        );
        $statement->execute(['booking_id' => $bookingId]);
        return (float)$statement->fetchColumn();
    }

    private function rejectTransaction(PDO $pdo, string $message, int $status): never
    {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        ApiResponse::json(false, $message, null, $status);
    }
}
