-- Jalankan sekali pada database yang sudah mengimpor futsal_booking.sql.
-- Permintaan batal tidak mengubah status booking sampai disetujui Admin.
CREATE TABLE booking_cancellation_requests (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id INT UNSIGNED NOT NULL,
  user_id INT UNSIGNED NOT NULL,
  alasan VARCHAR(1000) NOT NULL,
  status ENUM('pending', 'disetujui', 'ditolak') NOT NULL DEFAULT 'pending',
  bank_tujuan VARCHAR(100) NULL,
  nama_pemilik_rekening VARCHAR(150) NULL,
  nomor_rekening VARCHAR(64) NULL,
  catatan_admin VARCHAR(1000) NULL,
  diajukan_pada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  diproses_pada DATETIME NULL,
  diproses_oleh INT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_cancel_booking_status (booking_id, status, id),
  INDEX idx_cancel_status_date (status, diajukan_pada),
  CONSTRAINT fk_cancel_booking FOREIGN KEY (booking_id) REFERENCES booking(id),
  CONSTRAINT fk_cancel_user FOREIGN KEY (user_id) REFERENCES users(id),
  CONSTRAINT fk_cancel_admin FOREIGN KEY (diproses_oleh) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Satu permintaan yang disetujui hanya boleh menghasilkan satu refund.
CREATE TABLE booking_refunds (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cancellation_request_id BIGINT UNSIGNED NOT NULL,
  jumlah DECIMAL(12, 2) NOT NULL,
  status ENUM('menunggu', 'dikembalikan') NOT NULL DEFAULT 'menunggu',
  nomor_referensi VARCHAR(120) NULL,
  catatan_admin VARCHAR(1000) NULL,
  dikembalikan_pada DATETIME NULL,
  diproses_oleh INT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_refund_cancellation_request (cancellation_request_id),
  INDEX idx_refund_status_date (status, dikembalikan_pada),
  CONSTRAINT fk_refund_cancellation FOREIGN KEY (cancellation_request_id)
    REFERENCES booking_cancellation_requests(id),
  CONSTRAINT fk_refund_admin FOREIGN KEY (diproses_oleh) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
