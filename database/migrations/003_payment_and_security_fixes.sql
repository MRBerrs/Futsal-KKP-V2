-- HANYA UNTUK UPGRADE DARI DATABASE V1, JANGAN JALANKAN JIKA SUDAH IMPORT futsal_booking.sql
USE futsal_booking;

-- Jadwal boleh memiliki jam sama pada hari berbeda.
ALTER TABLE jadwal
    DROP INDEX uq_jadwal_jam,
    ADD UNIQUE KEY uq_jadwal_hari_jam (hari, jam_mulai, jam_selesai);

-- Booking batal harus dapat dipesan ulang; bentrok divalidasi oleh API.
ALTER TABLE booking DROP INDEX uq_booking_slot;

-- Satu booking dapat memiliki beberapa transaksi: DP lalu pelunasan.
-- Foreign key dilepas sementara karena MySQL membutuhkan index pendukung
-- sebelum unique index booking_id dihapus.
ALTER TABLE pembayaran
    DROP FOREIGN KEY fk_pembayaran_booking,
    DROP INDEX booking_id,
    ADD INDEX idx_pembayaran_booking_status (booking_id, status_verifikasi),
    ADD CONSTRAINT fk_pembayaran_booking
        FOREIGN KEY (booking_id) REFERENCES booking(id);

ALTER TABLE booking
    ADD INDEX idx_booking_slot_check (lapangan_id, tanggal_main, status),
    ADD INDEX idx_booking_tanggal (tanggal_main);

ALTER TABLE notifications
    ADD INDEX idx_notif_user_read (user_id, dibaca);
