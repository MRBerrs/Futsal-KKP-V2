# REST API

API dibuat dengan PHP native 8.1+ dan memakai format respons JSON yang konsisten. Aktifkan extension `pdo_mysql` dan `fileinfo`.

## Konfigurasi

Konfigurasi database dibaca dari environment PHP:

| Variable | Default lokal |
|---|---|
| `FUTSAL_DB_HOST` | `127.0.0.1` |
| `FUTSAL_DB_NAME` | `futsal_booking` |
| `FUTSAL_DB_USER` | `root` |
| `FUTSAL_DB_PASS` | kosong |
| `FUTSAL_APP_ENV` | `development` |
| `FUTSAL_CORS_ORIGINS` | daftar origin localhost untuk Flutter Web lokal |

Set `FUTSAL_APP_ENV=production` pada server production. API menolak konfigurasi database yang memakai `root` atau password kosong. Production harus memakai user database khusus dengan hak minimum, password kuat, HTTPS, dan origin web yang diizinkan di `FUTSAL_CORS_ORIGINS` (daftar URL lengkap dipisahkan koma, tanpa wildcard). Untuk Flutter Web lokal, localhost dengan port dinamis diizinkan hanya jika variable itu belum disetel. Aplikasi Android/iOS native tidak mengirim header `Origin`. Respons API ditandai `no-store` agar data profil dan transaksi tidak disimpan cache.

Untuk database lama, jalankan migration yang belum diterapkan satu kali sesuai urutan. Migration `006_login_rate_limit.sql` menambahkan batas lima kegagalan login per kombinasi jaringan/identitas dalam 15 menit dan index waktu pembayaran; database baru sudah mendapat tabel serta index tersebut dari `futsal_booking.sql`.

Schema fresh tidak lagi membuat akun admin default. Database lama yang pernah dibuat dari schema dengan akun `admin/admin` tetap menyimpan akun tersebut; buat Admin baru dengan password kuat, lalu nonaktifkan akun default lama sebelum production.

## Daftar endpoint

Semua URL relatif terhadap base URL API, misalnya `https://domain-anda/api`.

| Endpoint | Method | Akses |
|---|---|---|
| `app_update.php` | GET | Publik; info versi, changelog, dan unduhan |
| `login.php` | POST | Publik |
| `register.php` | POST | Publik; membuat akun customer |
| `logout.php` | POST | Semua role terautentikasi |
| `profile.php` | GET, PUT | Semua role terautentikasi |
| `settings.php` | GET | Semua role terautentikasi |
| `settings.php` | PUT | Admin |
| `members.php` | GET, POST, PUT | Admin |
| `lapangan.php` | GET, POST, PUT | Admin |
| `katalog_lapangan.php` | GET | Semua role terautentikasi |
| `jadwal.php` | GET | Semua role terautentikasi |
| `jadwal_hari_ini.php` | GET | Admin, staff |
| `booking.php` | GET, POST, PUT | Admin |
| `customer_booking.php` | POST | Customer |
| `my_bookings.php` | GET, PUT | Customer |
| `pembayaran.php` | GET, POST, PUT | Admin |
| `customer_payment.php` | POST multipart | Customer |
| `verifikasi_pembayaran.php` | PUT | Admin |
| `payment_proof.php?payment_id=<id>` | GET | Admin atau pemilik booking |
| `notifications.php` | GET, PUT | Semua role terautentikasi |
| `feedback.php` | GET | Semua role melihat masukan sendiri; Admin melihat seluruh masukan |
| `feedback.php` | POST | Semua role terautentikasi; kirim kritik/saran |
| `feedback.php` | PUT | Admin; tanggapi dan ubah status masukan |
| `laporan.php` | GET | Admin |
| `laporan_detail.php` | GET | Admin |

Endpoint terautentikasi menerima header `Authorization: Bearer <token>`. Body JSON memakai `Content-Type: application/json`, kecuali upload pembayaran yang memakai `multipart/form-data`.

Verifikasi pembayaran hanya dapat mengubah transaksi `pending` menjadi `disetujui` atau `ditolak`. Penolakan wajib menyertakan alasan. Customer melihat status verifikasi terakhir, alasan penolakan, dan dapat mengirim ulang pembayaran setelah transaksi ditolak. Pembayaran yang masih pending menghalangi pembayaran baru untuk booking yang sama; booking dengan pembayaran pending atau disetujui tidak dapat dibatalkan sebelum admin mengurusnya.

## Format respons

```json
{"success":true,"message":"Berhasil","data":{}}
```

Error juga memakai properti `success`, `message`, dan `data`; status HTTP membedakan validasi (`422`), autentikasi (`401`), hak akses (`403`), konflik booking (`409`), dan error server (`500`). Detail exception server ditulis ke PHP error log, bukan dikirim ke client.

## Struktur kode

```text
api/
|-- *.php                 Adapter endpoint publik; URL lama tetap kompatibel
|-- bootstrap.php         Autoloader PSR-4 sederhana untuk namespace App\
|-- config.php            Header HTTP dan facade kompatibilitas lama
`-- src/
    |-- Auth/             Autentikasi dan pemeriksaan role
    |-- Controllers/      Penanganan endpoint per domain
    |-- Core/             Database, Request, Response, dan Environment
    |-- Services/         Notifikasi, pengaturan, dan penyelesaian booking
    `-- cron/             Job CLI terjadwal (bukan endpoint web)
```

File endpoint di root API menjadi adapter yang memuat controller terkait. URL seperti `login.php`, `booking.php`, dan `customer_booking.php` tidak berubah, jadi aplikasi Flutter yang ada tetap kompatibel.

## Rilis pembaruan aplikasi

Setiap rilis, naikkan versi dan nomor build pada `flutter_app/pubspec.yaml`, lalu samakan `latest_version`, `latest_build`, `changelog`, dan `download_url` di `app_update.php`. Nomor build harus selalu naik. `download_url` harus mengarah ke APK/AAB melalui HTTPS. Aplikasi memeriksa versi saat dibuka dan menampilkan satu dialog untuk tiap build baru; Android tetap meminta pengguna mengunduh dan memasang APK sendiri.

## Aturan kerja

- Endpoint memvalidasi method, input, session, dan role sebelum membaca atau mengubah data.
- Query database menggunakan PDO prepared statement.
- Pembuatan booking mengunci row lapangan dalam transaksi agar pemeriksaan bentrok berlaku juga saat request datang bersamaan.
- Token acak dikirim hanya saat login; database menyimpan hash SHA-256 token.
- Letakkan akses HTTP/database di `Core`, identitas dan role di `Auth`, penanganan endpoint di `Controllers`, dan operasi lintas controller di `Services`.
- `config.php` hanya menyediakan facade kompatibilitas untuk endpoint lama. Controller baru memakai class pada `src/` secara langsung.
- SQL skema dan perubahan skema disimpan di `../database`; jangan mengedit database production secara manual tanpa migration dan backup.
- Nama database aplikasi adalah `futsal_booking`. Untuk instalasi baru, import `../database/futsal_booking.sql`, lalu opsional `../database/seed_demo.sql`; keduanya menarget database yang sama.
- Jangan jalankan migration setelah import skema fresh karena kolom/index sudah ada. Jalur upgrade V1 memakai 002 lalu 003. Database yang sudah memakai skema lengkap versi lama memakai 004 saja.

## Job terjadwal

Booking berstatus `konfirmasi` otomatis menjadi `selesai` setelah waktu `jam_selesai` terlewati. Jalankan `php api/cron/complete_bookings.php` setiap 5–10 menit melalui cron (Linux) atau Windows Task Scheduler (program `php`, argumen script `api/cron/complete_bookings.php`, direktori kerja root proyek). Job aman dijalankan berulang kali.

## Catatan deployment

Web server perlu PHP dengan `pdo_mysql`, `fileinfo`, dan izin tulis hanya pada folder upload bukti. Folder upload memuat aturan Apache untuk menolak akses langsung; endpoint `payment_proof.php` memeriksa admin atau kepemilikan booking sebelum mengirim file. Jika memakai Nginx atau server lain, pasang aturan setara agar `/uploads/` ditolak dari web. Checklist deployment lengkap ada di [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md).
