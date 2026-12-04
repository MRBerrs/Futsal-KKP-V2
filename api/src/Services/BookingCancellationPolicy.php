<?php
declare(strict_types=1);

namespace App\Services;

use DateTimeImmutable;

final class BookingCancellationPolicy
{
    public static function canRequest(
        string $bookingStatus,
        string $bookingDate,
        ?string $latestRequestStatus,
        DateTimeImmutable $today,
    ): bool {
        if (!in_array($bookingStatus, ['pending', 'konfirmasi'], true)) {
            return false;
        }
        if ($bookingDate <= $today->format('Y-m-d')) {
            return false;
        }
        return !in_array($latestRequestStatus, ['pending', 'disetujui'], true);
    }

    public static function canApprove(int $pendingPaymentCount): bool
    {
        return $pendingPaymentCount === 0;
    }

    public static function refundStatus(float $approvedPaidAmount): string
    {
        return $approvedPaidAmount > 0.0 ? 'menunggu' : 'tidak_perlu';
    }
}
