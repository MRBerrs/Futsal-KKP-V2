-- HANYA UNTUK DATABASE YANG SUDAH MEMAKAI SKEMA LAMA DARI futsal_booking.sql.
-- JANGAN JALANKAN PADA DATABASE FRESH YANG SUDAH DIIMPORT DARI futsal_booking.sql TERBARU.
-- Jangan jalankan bersama 002/003; file tersebut khusus jalur upgrade database V1.
USE futsal_booking;

ALTER TABLE jadwal
    MODIFY hari ENUM('semua', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu', 'minggu')
        NULL DEFAULT 'semua';

UPDATE jadwal SET hari = 'semua' WHERE hari IS NULL;

ALTER TABLE jadwal
    MODIFY hari ENUM('semua', 'senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu', 'minggu')
        NOT NULL DEFAULT 'semua';

ALTER TABLE operational_settings
    ADD COLUMN info_pembayaran TEXT NULL AFTER minimal_dp;

UPDATE lapangan SET harga_per_jam = 170000;
UPDATE operational_settings SET jam_buka = NULL, jam_tutup = NULL WHERE id = 1;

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

ALTER TABLE booking
    ADD INDEX idx_booking_slot_check (lapangan_id, tanggal_main, status),
    ADD INDEX idx_booking_tanggal (tanggal_main);

ALTER TABLE pembayaran
    ADD INDEX idx_pembayaran_booking_status (booking_id, status_verifikasi);

ALTER TABLE notifications
    ADD INDEX idx_notif_user_read (user_id, dibaca);
