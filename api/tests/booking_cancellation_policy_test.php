<?php
declare(strict_types=1);

require_once __DIR__ . '/../src/Services/BookingCancellationPolicy.php';

use App\Services\BookingCancellationPolicy;

$today = new DateTimeImmutable('2026-12-03');
$expect = static function (bool $condition, string $message = 'Expectation failed'): void {
    if (!$condition) {
        throw new RuntimeException($message);
    }
};

$expect(BookingCancellationPolicy::canRequest('pending', '2026-12-04', null, $today));
$expect(BookingCancellationPolicy::canRequest('konfirmasi', '2026-12-04', 'ditolak', $today));
$expect(!BookingCancellationPolicy::canRequest('pending', '2026-12-04', 'pending', $today));
$expect(!BookingCancellationPolicy::canRequest('pending', '2026-12-04', 'disetujui', $today));
$expect(!BookingCancellationPolicy::canRequest('selesai', '2026-12-04', null, $today));
$expect(!BookingCancellationPolicy::canRequest('batal', '2026-12-04', null, $today));
$expect(!BookingCancellationPolicy::canRequest('pending', '2026-12-03', null, $today));
$expect(!BookingCancellationPolicy::canRequest('pending', '2026-12-02', null, $today));

$expect(!BookingCancellationPolicy::canApprove(1), 'Admin must resolve pending payment proofs first.');
$expect(BookingCancellationPolicy::canApprove(0));
$expect(BookingCancellationPolicy::refundStatus(0.0) === 'tidak_perlu');
$expect(BookingCancellationPolicy::refundStatus(85000.0) === 'menunggu');

echo "booking_cancellation_policy_test: OK\n";
