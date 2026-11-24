---
name: PHP Backend & SQL Rules
description: Standar keamanan, response JSON, dan database untuk PHP Native API
globs: ["api/**/*.php", "database/**/*.sql"]
---

# PHP API & Database Rules
- **Database & Auth**: Selalu gunakan koneksi dan helper dari `api/config.php`. Gunakan *prepared statements* (PDO/MySQLi) untuk semua query SQL; dilarang menggabungkan string input user langsung ke query.
- **JSON Contract**: Semua endpoint (`booking.php`, `customer_payment.php`, dll.) wajib mengembalikan header `Content-Type: application/json` dengan struktur response dan HTTP status code yang konsisten.
- **File Upload**: Validasi ekstensi dan ukuran file untuk bukti pembayaran yang masuk ke `api/uploads/`.
-