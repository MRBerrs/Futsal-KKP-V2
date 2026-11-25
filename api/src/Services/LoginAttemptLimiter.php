<?php
declare(strict_types=1);

namespace App\Services;

use PDO;
use Throwable;

final class LoginAttemptLimiter
{
    private const MAX_FAILURES = 5;

    public static function key(string $identifier): string
    {
        $ipAddress = trim((string)($_SERVER['REMOTE_ADDR'] ?? 'unknown'));
        if (filter_var($ipAddress, FILTER_VALIDATE_IP) === false) {
            $ipAddress = 'unknown';
        }

        // Persist only a hash so usernames and addresses are not stored in clear text.
        return hash('sha256', strtolower(trim($identifier)) . "\0" . $ipAddress);
    }

    public static function isBlocked(PDO $pdo, string $key): bool
    {
        $statement = $pdo->prepare(
            'SELECT blocked_until > NOW() FROM login_attempts WHERE key_hash = :key LIMIT 1'
        );
        $statement->execute(['key' => $key]);
        return (bool)$statement->fetchColumn();
    }

    public static function recordFailure(PDO $pdo, string $key): void
    {
        $pdo->beginTransaction();
        try {
            $insert = $pdo->prepare(
                'INSERT IGNORE INTO login_attempts (key_hash, failed_attempts, window_started_at)
                 VALUES (:key, 0, NOW())'
            );
            $insert->execute(['key' => $key]);

            $select = $pdo->prepare(
                'SELECT failed_attempts,
                        window_started_at < DATE_SUB(NOW(), INTERVAL 15 MINUTE) AS window_expired
                 FROM login_attempts WHERE key_hash = :key FOR UPDATE'
            );
            $select->execute(['key' => $key]);
            $attempt = $select->fetch();
            $failedAttempts = (int)$attempt['failed_attempts'];
            $expired = (bool)$attempt['window_expired'];
            $nextAttempts = ($expired ? 0 : $failedAttempts) + 1;

            $update = $pdo->prepare(
                'UPDATE login_attempts
                 SET failed_attempts = :attempts,
                     window_started_at = CASE WHEN :expired = 1 THEN NOW() ELSE window_started_at END,
                     blocked_until = CASE
                         WHEN :attempts_for_block >= ' . self::MAX_FAILURES .
                         ' THEN DATE_ADD(NOW(), INTERVAL 15 MINUTE) ELSE NULL END
                 WHERE key_hash = :key'
            );
            $update->execute([
                'attempts' => $nextAttempts,
                'expired' => $expired ? 1 : 0,
                'attempts_for_block' => $nextAttempts,
                'key' => $key,
            ]);
            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }
    }

    public static function clear(PDO $pdo, string $key): void
    {
        $statement = $pdo->prepare('DELETE FROM login_attempts WHERE key_hash = :key');
        $statement->execute(['key' => $key]);
    }

    public static function cleanup(PDO $pdo): void
    {
        $pdo->exec(
            'DELETE FROM login_attempts
             WHERE window_started_at < DATE_SUB(NOW(), INTERVAL 1 DAY)
               AND (blocked_until IS NULL OR blocked_until < NOW())'
        );
    }
}
