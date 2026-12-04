CREATE DATABASE IF NOT EXISTS futsal_booking
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE futsal_booking;

CREATE TABLE users (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  nama VARCHAR(100) NOT NULL,
  no_telepon VARCHAR(30) NULL,
  email VARCHAR(120) NULL UNIQUE,
  foto_profil VARCHAR(255) NULL,
  role ENUM('admin', 'staff', 'customer') NOT NULL DEFAULT 'customer',
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE api_tokens (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  token CHAR(64) NOT NULL UNIQUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NULL,
  CONSTRAINT fk_token_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE login_attempts (
  key_hash CHAR(64) NOT NULL PRIMARY KEY,
  failed_attempts SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  window_started_at DATETIME NOT NULL,
  blocked_until DATETIME NULL,
  INDEX idx_login_attempt_window (window_started_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE members (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NULL UNIQUE,
  kode_member VARCHAR(30) NOT NULL UNIQUE,
  nama VARCHAR(100) NOT NULL,
  no_telepon VARCHAR(30) NOT NULL,
  email VARCHAR(120) NULL,
  alamat TEXT NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_member_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE lapangan (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  kode VARCHAR(30) NOT NULL UNIQUE,
  nama VARCHAR(100) NOT NULL,
  deskripsi TEXT NULL,
  fasilitas TEXT NULL,
  foto VARCHAR(255) NULL,
  harga_per_jam DECIMAL(12, 2) NOT NULL,
  status ENUM('aktif', 'nonaktif') NOT NULL DEFAULT 'aktif',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE jadwal (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  hari ENUM('semua', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu', 'minggu') NOT NULL DEFAULT 'semua',
  jam_mulai TIME NOT NULL,
  jam_selesai TIME NOT NULL,
  harga_override DECIMAL(12, 2) NULL,
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uq_jadwal_hari_jam (hari, jam_mulai, jam_selesai)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE booking (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  kode_booking VARCHAR(30) NOT NULL UNIQUE,
  member_id INT UNSIGNED NOT NULL,
  lapangan_id INT UNSIGNED NOT NULL,
  jadwal_id INT UNSIGNED NOT NULL,
  durasi_jam DECIMAL(4, 2) NOT NULL DEFAULT 1,
  tanggal_main DATE NOT NULL,
  total_harga DECIMAL(12, 2) NOT NULL,
  status ENUM('pending', 'konfirmasi', 'selesai', 'batal') NOT NULL DEFAULT 'pending',
  sumber ENUM('online', 'offline', 'walk_in') NOT NULL DEFAULT 'online',
  dibuat_oleh INT UNSIGNED NOT NULL,
  catatan TEXT NULL,
  dibatalkan_pada DATETIME NULL,
  alasan_batal TEXT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_booking_slot_check (lapangan_id, tanggal_main, status),
  INDEX idx_booking_tanggal (tanggal_main),
  CONSTRAINT fk_booking_member FOREIGN KEY (member_id) REFERENCES members(id),
  CONSTRAINT fk_booking_lapangan FOREIGN KEY (lapangan_id) REFERENCES lapangan(id),
  CONSTRAINT fk_booking_jadwal FOREIGN KEY (jadwal_id) REFERENCES jadwal(id),
  CONSTRAINT fk_booking_user FOREIGN KEY (dibuat_oleh) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Satu booking dapat memiliki banyak pembayaran (DP, pelunasan, atau percobaan ulang).
CREATE TABLE pembayaran (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id INT UNSIGNED NOT NULL,
  jumlah DECIMAL(12, 2) NOT NULL DEFAULT 0,
  metode ENUM('tunai', 'transfer', 'qris') NOT NULL,
  bukti_pembayaran VARCHAR(255) NULL,
  status ENUM('belum_bayar', 'dp', 'lunas') NOT NULL DEFAULT 'belum_bayar',
  status_verifikasi ENUM('pending', 'disetujui', 'ditolak') NOT NULL DEFAULT 'pending',
  catatan_admin TEXT NULL,
  dibayar_pada DATETIME NULL,
  dicatat_oleh INT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_pembayaran_booking_status (booking_id, status_verifikasi),
  INDEX idx_pembayaran_created_at (created_at),
  CONSTRAINT fk_pembayaran_booking FOREIGN KEY (booking_id) REFERENCES booking(id),
  CONSTRAINT fk_pembayaran_user FOREIGN KEY (dicatat_oleh) REFERENCES users(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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

-- Tidak ada akun admin bawaan. Buat akun pertama melalui `php api/cli/create_admin.php`.

INSERT INTO lapangan (kode, nama, deskripsi, fasilitas, harga_per_jam) VALUES
  ('LAP-001', 'Lapangan 1', 'Lapangan futsal sintetis', 'Lampu malam, toilet, parkir', 170000),
  ('LAP-002', 'Lapangan 2', 'Lapangan futsal sintetis', 'Lampu malam, toilet, parkir', 170000);

CREATE TABLE notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  booking_id INT UNSIGNED NULL,
  judul VARCHAR(150) NOT NULL,
  pesan TEXT NOT NULL,
  dibaca TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_notif_user_read (user_id, dibaca),
  CONSTRAINT fk_notification_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_notification_booking FOREIGN KEY (booking_id) REFERENCES booking(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE app_feedback (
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

CREATE TABLE app_feedback (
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

CREATE TABLE operational_settings (
  id TINYINT UNSIGNED PRIMARY KEY,
  nama_usaha VARCHAR(150) NOT NULL DEFAULT 'Jaya Raya Futsal Academy',
  alamat TEXT NULL,
  jam_buka TIME NULL,
  jam_tutup TIME NULL,
  aturan_pembatalan TEXT NULL,
  minimal_dp DECIMAL(5, 2) NOT NULL DEFAULT 50.00,
  info_pembayaran TEXT NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO operational_settings (id, nama_usaha, jam_buka, jam_tutup, aturan_pembatalan)
VALUES (1, 'Jaya Raya Futsal Academy', NULL, NULL, 'Pembatalan dilakukan sebelum jadwal bermain dimulai.');

INSERT INTO jadwal (jam_mulai, jam_selesai) VALUES
  ('00:00:00', '01:00:00'),
  ('01:00:00', '02:00:00'),
  ('02:00:00', '03:00:00'),
  ('03:00:00', '04:00:00'),
  ('04:00:00', '05:00:00'),
  ('05:00:00', '06:00:00'),
  ('06:00:00', '07:00:00'),
  ('07:00:00', '08:00:00'),
  ('08:00:00', '09:00:00'),
  ('09:00:00', '10:00:00'),
  ('10:00:00', '11:00:00'),
  ('11:00:00', '12:00:00'),
  ('12:00:00', '13:00:00'),
  ('13:00:00', '14:00:00'),
  ('14:00:00', '15:00:00'),
  ('15:00:00', '16:00:00'),
  ('16:00:00', '17:00:00'),
  ('17:00:00', '18:00:00'),
  ('18:00:00', '19:00:00'),
  ('19:00:00', '20:00:00'),
  ('20:00:00', '21:00:00'),
  ('21:00:00', '22:00:00'),
  ('22:00:00', '23:00:00'),
  ('23:00:00', '23:59:59');
