# Laporan Black Box Testing

## Identitas

- Aplikasi: Sistem Booking Futsal Jaya Raya
- Platform validasi kode: Flutter dan PHP REST API
- Metode: Black Box Testing berbasis skenario input-output
- Status laporan: Pengujian API runtime selesai; UI dan skenario admin masih perlu UAT

## Keterangan Status

- **Lulus**: hasil sudah dibuktikan oleh test otomatis atau validasi kode.
- **Belum Diuji**: membutuhkan server Laragon, database, browser, perangkat Windows, atau Android.
- **Perlu Perbaikan**: hasil aktual belum sesuai kebutuhan.

## Validasi Teknis Revisi Ini

| ID | Skenario | Hasil | Bukti |
|---|---|---|---|
| BB-A01 | Analyze kode Dart | Lulus | `dart analyze lib` tanpa issue; Flutter CLI wrapper gagal menemukan Git di PATH |
| BB-A02 | Widget login tanpa session | Belum Diuji | `flutter test` belum dapat dijalankan pada revisi ini |
| BB-A03 | Seluruh endpoint PHP bebas syntax error | Lulus | `php -l` pada seluruh endpoint, termasuk endpoint bukti pembayaran baru |
| BB-A04 | Model dan repository PBO teranalisis | Lulus | `dart analyze lib` tanpa issue |
| BB-A05 | Form pembayaran bebas overflow secara layout statis | Belum Diuji ulang | Uji UI perlu dijalankan pada revisi ini |
| BB-A06 | PDF dapat dikompilasi | Belum Diuji | Perlu build/analyzer Flutter |

## Skenario Black Box Aplikasi

| ID | Skenario | Input | Output yang Diharapkan | Status |
|---|---|---|---|---|
| BB-01 | Login Admin valid | Username/password benar | Masuk dashboard Admin | Belum Diuji runtime |
| BB-02 | Login password salah | Password salah | Pesan login gagal | Lulus (HTTP 401) |
| BB-03 | Register customer valid | Data lengkap dan password valid | Akun customer dibuat | Lulus (HTTP 201) |
| BB-04 | Register username duplikat | Username yang sudah terdaftar | Pesan username sudah digunakan | Lulus (HTTP 409) |
| BB-05 | Login Customer | Akun customer valid | Masuk dashboard customer | Lulus (HTTP 200, token diterima) |
| BB-06 | Edit profil | Nama/telepon/email baru | Profil tersimpan | Belum Diuji runtime |
| BB-07 | Lihat katalog lapangan | Customer membuka katalog | Lapangan, harga, fasilitas tampil | Lulus (HTTP 200) |
| BB-08 | Booking valid | Lapangan, tanggal, jam, durasi 3 jam lintas tengah malam | Booking dibuat dan kode booking tampil | Lulus (HTTP 200); bug ID booking notifikasi diperbaiki |
| BB-09 | Booking tanggal lampau | Tanggal sebelum hari ini | Booking ditolak | Lulus (HTTP 422) |
| BB-10 | Booking bentrok | Booking lain mengisi rentang yang sama, termasuk tanggal sebelumnya | Booking ditolak | Lulus (HTTP 409) setelah perbaikan query lintas tengah malam |
| BB-11 | Riwayat booking | Customer membuka Booking Saya | Data booking tampil | Lulus (HTTP 200) |
| BB-12 | Batal booking valid | Booking masa depan | Status berubah menjadi batal | Lulus (HTTP 200) |
| BB-13 | Batal booking selesai | Booking selesai/lampau | Pembatalan ditolak | Belum Diuji runtime |
| BB-14 | Upload pembayaran valid | Jumlah dan bukti JPG/PNG/PDF | Pembayaran pending | Belum Diuji runtime |
| BB-15 | Upload file terlalu besar | File lebih dari 5 MB | Upload ditolak | Belum Diuji runtime |
| BB-16 | Verifikasi pembayaran | Admin memilih Setujui | Status disetujui dan customer mendapat notifikasi | Belum Diuji runtime |
| BB-17 | Tolak pembayaran | Admin memilih Tolak + catatan | Status ditolak dan catatan tersimpan | Belum Diuji runtime |
| BB-18 | Notifikasi booking | Booking berhasil dibuat | Notifikasi tercatat dan terkait ke booking | Booking berhasil setelah perbaikan, isi daftar notifikasi belum diverifikasi terpisah |
| BB-19 | Pengingat booking | Ada jadwal besok | Pengingat dibuat satu kali | Belum Diuji runtime |
| BB-20 | Booking offline | Admin mengisi form booking | Booking offline tersimpan | Belum Diuji runtime |
| BB-21 | Kelola member | Admin tambah/edit member | Data tersimpan dan tampil | Belum Diuji runtime |
| BB-22 | Kelola lapangan | Admin tambah/edit/status lapangan | Data tersimpan dan tampil | Belum Diuji runtime |
| BB-23 | Jadwal hari ini | User membuka jadwal | Status tersedia/terpesan tampil | Belum Diuji runtime |
| BB-24 | Filter laporan tanggal | Admin memilih periode | Ringkasan sesuai periode | Belum Diuji runtime |
| BB-25 | Cetak nota pembayaran | Klik ikon print | PDF nota tampil | Belum Diuji runtime |
| BB-26 | Cetak faktur booking | Klik ikon print | PDF faktur tampil | Belum Diuji runtime |
| BB-27 | Cetak laporan booking | Pilih laporan booking | PDF tabel booking tampil | Belum Diuji runtime |
| BB-28 | Cetak laporan pendapatan | Pilih laporan pendapatan | PDF pendapatan tampil | Belum Diuji runtime |
| BB-29 | Cetak laporan pelanggan | Menu laporan lainnya | PDF pelanggan tampil | Belum Diuji runtime |
| BB-30 | Cetak laporan pembayaran | Menu laporan lainnya | PDF pembayaran tampil | Belum Diuji runtime |
| BB-31 | PDF grayscale | Membuka PDF | Tidak ada warna aksen | Implementasi selesai, runtime belum diuji |
| BB-32 | Overflow form pembayaran | Membuka dialog pembayaran pada layar kecil | Tidak ada bottom overflow | Implementasi selesai, runtime belum diuji |

## Kriteria Penerimaan

- Login/register berhasil tanpa crash.
- Customer dapat booking lapangan sampai mendapat kode booking.
- Admin dapat memproses booking dan pembayaran.
- Pembayaran customer dapat diverifikasi.
- Notifikasi status booking/pembayaran tampil.
- Enam PDF dapat dibuat.
- Tidak ada overflow pada form utama.
- Semua data tersimpan pada database.

## Kesimpulan Sementara

Pada 21 November 2026, API source di workspace diuji langsung melalui HTTP dengan Laragon PHP dan database aktif. Skenario autentikasi/register, akses settings/katalog/jadwal/riwayat, booking, penolakan tanggal lampau, hak akses, bentrok lintas tengah malam, pembatalan, dan logout memberikan hasil sesuai harapan. Pengujian menemukan dua masalah: ID booking dibaca setelah commit sehingga notifikasi memakai ID `0`, serta pengecekan bentrok saat membuat booking tidak melihat booking yang dimulai hari sebelumnya. Keduanya sudah diperbaiki dan skenario terkait lulus saat diulang. Data akun dan booking sementara yang dibuat selama pengujian sudah dibersihkan.

Laporan ini belum menyatakan aplikasi siap rilis secara menyeluruh. Login admin, alur verifikasi pembayaran, unggah bukti, laporan/PDF, serta UI Flutter di Chrome/Android belum diuji runtime. Laragon Apache sebelumnya menunjuk ke salinan lama di `C:\laragon\www\futsal`; pengujian API di atas memakai source workspace melalui PHP built-in server agar hasilnya sesuai kode yang sedang diperiksa. PHP CLI Laragon mengeluarkan peringatan konfigurasi modul `pdo_mysql` duplikat dan driver Firebird/Oracle yang tidak ditemukan, meski koneksi database dan skenario di atas berjalan.
