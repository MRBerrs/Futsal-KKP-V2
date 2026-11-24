-- HANYA UNTUK DATABASE YANG SUDAH ADA DAN BELUM MEMILIKI UNIQUE KEY users.email.
-- Database baru dari futsal_booking.sql sudah memiliki batasan unik ini.
USE futsal_booking;

-- Jalankan pemeriksaan ini lebih dulu. Pastikan hasilnya kosong sebelum ALTER TABLE.
SELECT LOWER(TRIM(email)) AS email_duplikat, COUNT(*) AS jumlah
FROM users
WHERE email IS NOT NULL AND TRIM(email) <> ''
GROUP BY LOWER(TRIM(email))
HAVING COUNT(*) > 1;

ALTER TABLE users
  ADD UNIQUE KEY uq_users_email (email);
