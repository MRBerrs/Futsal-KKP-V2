USE futsal_booking;

-- Dataset lokal untuk menguji operasional 24 jam dan alur booking/pembayaran.
-- LOCAL/TEST ONLY: seed ini mengubah semua tarif menjadi Rp170.000 dan membuat transaksi dummy.
-- Import database/futsal_booking.sql terlebih dahulu.
-- Akun customer dummy: dummy_andi dan dummy_bela
-- Password kedua akun: DemoFutsal123!
-- Semua email memakai pola username@gmail.com.

-- Akun demo lokal saja. Jangan impor seed ini ke production.
INSERT IGNORE INTO users (username, password_hash, nama, email, role)
VALUES ('admin', '$2y$12$52G2fB4LMeP3r63aidQRfuCTBqbdNwIertuPw0cCRzxFynByRQGIK', 'Administrator Demo', 'admin@gmail.com', 'admin');

UPDATE lapangan
SET harga_per_jam = 170000;

UPDATE users
SET email = 'admin@gmail.com'
WHERE username = 'admin' AND (email IS NULL OR email = '');

UPDATE operational_settings
SET jam_buka = NULL,
    jam_tutup = NULL,
    info_pembayaran = 'DATA TEST - jangan gunakan untuk transfer sungguhan.'
WHERE id = 1;

INSERT IGNORE INTO jadwal (hari, jam_mulai, jam_selesai) VALUES
  ('semua', '00:00:00', '01:00:00'),
  ('semua', '01:00:00', '02:00:00'),
  ('semua', '02:00:00', '03:00:00'),
  ('semua', '03:00:00', '04:00:00'),
  ('semua', '04:00:00', '05:00:00'),
  ('semua', '05:00:00', '06:00:00'),
  ('semua', '06:00:00', '07:00:00'),
  ('semua', '07:00:00', '08:00:00'),
  ('semua', '08:00:00', '09:00:00'),
  ('semua', '09:00:00', '10:00:00'),
  ('semua', '10:00:00', '11:00:00'),
  ('semua', '11:00:00', '12:00:00'),
  ('semua', '12:00:00', '13:00:00'),
  ('semua', '13:00:00', '14:00:00'),
  ('semua', '14:00:00', '15:00:00'),
  ('semua', '15:00:00', '16:00:00'),
  ('semua', '16:00:00', '17:00:00'),
  ('semua', '17:00:00', '18:00:00'),
  ('semua', '18:00:00', '19:00:00'),
  ('semua', '19:00:00', '20:00:00'),
  ('semua', '20:00:00', '21:00:00'),
  ('semua', '21:00:00', '22:00:00'),
  ('semua', '22:00:00', '23:00:00'),
  ('semua', '23:00:00', '23:59:59');

INSERT IGNORE INTO users
  (username, password_hash, nama, no_telepon, email, role)
VALUES
  ('dummy_andi', '$2y$12$MfNyFymNjKtatssOSXqUgOsMrGAJd2GdVem9O4.hbkNTrgt4j7Gki', 'Andi Pratama', '081200000101', 'dummy_andi@gmail.com', 'customer'),
  ('dummy_bela', '$2y$12$MfNyFymNjKtatssOSXqUgOsMrGAJd2GdVem9O4.hbkNTrgt4j7Gki', 'Bela Putri', '081200000102', 'dummy_bela@gmail.com', 'customer');

INSERT IGNORE INTO members (user_id, kode_member, nama, no_telepon, email)
SELECT id, 'MBR-DEMO-001', 'Andi Pratama', '081200000101', 'dummy_andi@gmail.com'
FROM users WHERE username = 'dummy_andi';

INSERT IGNORE INTO members (user_id, kode_member, nama, no_telepon, email)
SELECT id, 'MBR-DEMO-002', 'Bela Putri', '081200000102', 'dummy_bela@gmail.com'
FROM users WHERE username = 'dummy_bela';

-- Booking 3 jam mulai pukul 22.00 untuk menguji rentang lintas tengah malam.
INSERT INTO booking
  (kode_booking, member_id, lapangan_id, jadwal_id, durasi_jam, tanggal_main,
   total_harga, status, sumber, dibuat_oleh, catatan)
SELECT
  'DEMO-24H-001', m.id, l.id, j.id, 3, CURRENT_DATE + INTERVAL 1 DAY,
  l.harga_per_jam * 3, 'konfirmasi', 'online', u.id,
  'Dummy booking lintas tengah malam'
FROM members m
INNER JOIN users u ON u.id = m.user_id AND u.username = 'dummy_andi'
INNER JOIN lapangan l ON l.kode = 'LAP-001'
INNER JOIN jadwal j ON j.hari = 'semua' AND j.jam_mulai = '22:00:00'
WHERE m.kode_member = 'MBR-DEMO-001'
  AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.kode_booking = 'DEMO-24H-001');

-- Booking pending untuk menguji daftar booking dan pembayaran customer.
INSERT INTO booking
  (kode_booking, member_id, lapangan_id, jadwal_id, durasi_jam, tanggal_main,
   total_harga, status, sumber, dibuat_oleh, catatan)
SELECT
  'DEMO-24H-002', m.id, l.id, j.id, 1, CURRENT_DATE + INTERVAL 2 DAY,
  l.harga_per_jam, 'pending', 'online', u.id,
  'Dummy booking pending'
FROM members m
INNER JOIN users u ON u.id = m.user_id AND u.username = 'dummy_bela'
INNER JOIN lapangan l ON l.kode = 'LAP-002'
INNER JOIN jadwal j ON j.hari = 'semua' AND j.jam_mulai = '10:00:00'
WHERE m.kode_member = 'MBR-DEMO-002'
  AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.kode_booking = 'DEMO-24H-002');

-- Booking selesai kemarin untuk menguji riwayat pelanggan dan laporan.
INSERT INTO booking
  (kode_booking, member_id, lapangan_id, jadwal_id, durasi_jam, tanggal_main,
   total_harga, status, sumber, dibuat_oleh, catatan)
SELECT
  'DEMO-24H-003', m.id, l.id, j.id, 1, CURRENT_DATE - INTERVAL 1 DAY,
  l.harga_per_jam, 'selesai', 'walk_in', u.id,
  'Dummy booking selesai'
FROM members m
INNER JOIN users u ON u.id = m.user_id AND u.username = 'dummy_andi'
INNER JOIN lapangan l ON l.kode = 'LAP-002'
INNER JOIN jadwal j ON j.hari = 'semua' AND j.jam_mulai = '18:00:00'
WHERE m.kode_member = 'MBR-DEMO-001'
  AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.kode_booking = 'DEMO-24H-003');

-- Pembayaran DP yang sudah disetujui; tidak ada file bukti palsu.
INSERT INTO pembayaran
  (booking_id, jumlah, metode, status, status_verifikasi, dibayar_pada, dicatat_oleh)
SELECT b.id, 255000, 'tunai', 'dp', 'disetujui', NOW(), admin.id
FROM booking b
INNER JOIN users admin ON admin.username = 'admin'
WHERE b.kode_booking = 'DEMO-24H-001'
  AND NOT EXISTS (SELECT 1 FROM pembayaran p WHERE p.booking_id = b.id);

INSERT INTO pembayaran
  (booking_id, jumlah, metode, status, status_verifikasi, dibayar_pada, dicatat_oleh)
SELECT b.id, b.total_harga, 'tunai', 'lunas', 'disetujui', NOW(), admin.id
FROM booking b
INNER JOIN users admin ON admin.username = 'admin'
WHERE b.kode_booking = 'DEMO-24H-003'
  AND NOT EXISTS (SELECT 1 FROM pembayaran p WHERE p.booking_id = b.id);
