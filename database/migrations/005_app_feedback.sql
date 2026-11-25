-- HANYA UNTUK DATABASE LAMA YANG BELUM MEMILIKI TABEL app_feedback.
-- Schema fresh dari futsal_booking.sql sudah menyertakan tabel ini.
USE futsal_booking;

CREATE TABLE IF NOT EXISTS app_feedback (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NULL,
  kategori ENUM('bug', 'saran', 'keluhan', 'lainnya') NOT NULL,
  judul VARCHAR(100) NOT NULL,
  pesan TEXT NOT NULL,
  status ENUM('baru', 'diproses', 'selesai') NOT NULL DEFAULT 'baru',
  tanggapan_admin TEXT NULL,
  dijawab_oleh INT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_feedback_user_created (user_id, created_at),
  INDEX idx_feedback_status_created (status, created_at),
  CONSTRAINT fk_feedback_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_feedback_admin FOREIGN KEY (dijawab_oleh) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
