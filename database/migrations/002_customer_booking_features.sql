-- HANYA UNTUK UPGRADE DARI DATABASE V1, JANGAN JALANKAN JIKA SUDAH IMPORT futsal_booking.sql
USE futsal_booking;

ALTER TABLE users
  MODIFY role ENUM('admin', 'staff', 'customer') NOT NULL DEFAULT 'customer',
  ADD COLUMN no_telepon VARCHAR(30) NULL AFTER nama,
  ADD COLUMN email VARCHAR(120) NULL AFTER no_telepon,
  ADD COLUMN foto_profil VARCHAR(255) NULL AFTER email;

ALTER TABLE members
  ADD COLUMN user_id INT UNSIGNED NULL AFTER id,
  ADD UNIQUE KEY uq_member_user (user_id),
  ADD CONSTRAINT fk_member_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL;

ALTER TABLE lapangan
  ADD COLUMN kode VARCHAR(30) NULL AFTER id,
  ADD COLUMN deskripsi TEXT NULL AFTER nama,
  ADD COLUMN fasilitas TEXT NULL AFTER deskripsi,
  ADD COLUMN foto VARCHAR(255) NULL AFTER fasilitas;

UPDATE lapangan
SET kode = CONCAT('LAP-', id)
WHERE kode IS NULL;

ALTER TABLE lapangan
  MODIFY kode VARCHAR(30) NOT NULL UNIQUE;

UPDATE lapangan SET harga_per_jam = 170000;

ALTER TABLE jadwal
  ADD COLUMN hari ENUM('semua', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu', 'minggu') NOT NULL DEFAULT 'semua' AFTER id,
  ADD COLUMN harga_override DECIMAL(12, 2) NULL AFTER jam_selesai;

ALTER TABLE booking
  ADD COLUMN durasi_jam DECIMAL(4, 2) NOT NULL DEFAULT 1 AFTER jadwal_id,
  ADD COLUMN sumber ENUM('online', 'offline', 'walk_in') NOT NULL DEFAULT 'online' AFTER status,
  ADD COLUMN dibatalkan_pada DATETIME NULL AFTER catatan,
  ADD COLUMN alasan_batal TEXT NULL AFTER dibatalkan_pada;

ALTER TABLE pembayaran
  ADD COLUMN bukti_pembayaran VARCHAR(255) NULL AFTER metode,
  ADD COLUMN status_verifikasi ENUM('pending', 'disetujui', 'ditolak') NOT NULL DEFAULT 'pending' AFTER status,
  ADD COLUMN catatan_admin TEXT NULL AFTER status_verifikasi;

CREATE TABLE notifications (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  booking_id INT UNSIGNED NULL,
  judul VARCHAR(150) NOT NULL,
  pesan TEXT NOT NULL,
  dibaca TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notification_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_notification_booking FOREIGN KEY (booking_id) REFERENCES booking(id) ON DELETE SET NULL
);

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
);

INSERT INTO operational_settings (id, nama_usaha, jam_buka, jam_tutup, aturan_pembatalan)
VALUES (1, 'Jaya Raya Futsal Academy', NULL, NULL, 'Pembatalan dilakukan sebelum jadwal bermain dimulai.');

INSERT IGNORE INTO jadwal (jam_mulai, jam_selesai) VALUES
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
