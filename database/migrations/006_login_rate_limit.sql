-- Jalankan satu kali pada database yang dibuat sebelum login_attempts tersedia.
CREATE TABLE IF NOT EXISTS login_attempts (
  key_hash CHAR(64) NOT NULL PRIMARY KEY,
  failed_attempts SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  window_started_at DATETIME NOT NULL,
  blocked_until DATETIME NULL,
  INDEX idx_login_attempt_window (window_started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET @payment_created_index_exists = (
  SELECT COUNT(*) FROM information_schema.statistics
  WHERE table_schema = DATABASE()
    AND table_name = 'pembayaran'
    AND index_name = 'idx_pembayaran_created_at'
);
SET @payment_created_index_sql = IF(
  @payment_created_index_exists = 0,
  'CREATE INDEX idx_pembayaran_created_at ON pembayaran (created_at)',
  'SELECT 1'
);
PREPARE add_payment_created_index FROM @payment_created_index_sql;
EXECUTE add_payment_created_index;
DEALLOCATE PREPARE add_payment_created_index;
