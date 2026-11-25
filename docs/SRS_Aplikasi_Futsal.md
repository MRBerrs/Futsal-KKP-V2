# Software Requirements Specification (SRS)
## Aplikasi Pengelolaan Pemesanan Lapangan Futsal
### Jaya Raya Futsal Academy

## 1. Pendahuluan

### 1.1 Tujuan Dokumen

Dokumen ini menjelaskan kebutuhan perangkat lunak untuk aplikasi pengelolaan pemesanan lapangan futsal berbasis Android pada Jaya Raya Futsal Academy. Dokumen digunakan sebagai acuan analisis, perancangan, implementasi, dan pengujian aplikasi.

### 1.2 Tujuan Sistem

Sistem membantu customer melakukan pemesanan lapangan secara mandiri dan membantu Admin/Staff mengelola operasional Jaya Raya Futsal Academy melalui satu aplikasi.

### 1.3 Ruang Lingkup Sistem

Sistem mencakup:

- Registrasi dan login customer, serta login Admin/Staff.
- Profil customer dan katalog lapangan.
- Pemesanan online oleh customer dan booking walk-in oleh Admin.
- Pemeriksaan bentrok untuk seluruh durasi booking.
- Riwayat dan pembatalan booking customer sesuai aturan sistem.
- Pengiriman bukti pembayaran dan verifikasi pembayaran oleh Admin.
- Pengelolaan member, lapangan, booking, dan pembayaran oleh Admin.
- Tampilan jadwal operasional untuk Staff.
- Notifikasi dalam aplikasi.
- Laporan booking, pembayaran, pelanggan, lapangan, dan pendapatan serta dokumen PDF.

Sistem tidak mencakup:

- Payment gateway otomatis.
- Notifikasi WhatsApp otomatis.
- Chat pelanggan.
- Pengelolaan gaji karyawan.
- Akuntansi lengkap.
- Integrasi Google Maps.

### 1.4 Pengguna Sistem

#### Admin

Admin dapat mengelola member, lapangan, booking, pembayaran, verifikasi bukti pembayaran, dan laporan.

#### Staff/Kasir

Staff dapat melihat jadwal operasional hari ini. Hak pengelolaan transaksi saat ini dibatasi oleh API dan perlu disesuaikan jika proses bisnis mengharuskan Staff membuat booking atau mencatat pembayaran.

#### Customer

Customer dapat mendaftar, mengubah profil, melihat katalog, membuat dan membatalkan booking, melihat riwayat, mengirim bukti pembayaran, dan menerima notifikasi.

Role Petugas Lapangan terpisah belum tersedia pada implementasi saat ini.

## 2. Teknologi yang Digunakan

| Komponen | Teknologi |
|---|---|
| Aplikasi mobile | Flutter |
| Bahasa aplikasi mobile | Dart |
| Backend | PHP REST API |
| Format komunikasi | JSON |
| Basis data | MySQL |
| Web server lokal | Apache/XAMPP |
| Server produksi | Hosting PHP dan MySQL |
| Pengujian | Black-box Testing dan UAT |

## 3. Kebutuhan Fungsional

| ID | Kebutuhan |
|---|---|
| FR-001 | Sistem dapat melakukan login dengan username dan password. |
| FR-002 | Sistem dapat membedakan hak akses berdasarkan role pengguna. |
| FR-003 | Admin dapat melihat data member. |
| FR-004 | Admin dapat menambah data member. |
| FR-005 | Admin dapat mengubah data member. |
| FR-006 | Admin dapat menonaktifkan data member. |
| FR-007 | Admin dapat melihat data lapangan. |
| FR-008 | Admin dapat menambah data lapangan. |
| FR-009 | Admin dapat mengubah harga dan status lapangan. |
| FR-010 | User dapat melihat jadwal lapangan. |
| FR-011 | Admin dapat membuat booking walk-in. |
| FR-012 | Sistem dapat memeriksa ketersediaan lapangan dan jadwal. |
| FR-013 | Sistem dapat mencegah double booking. |
| FR-014 | Sistem dapat menghitung total harga booking. |
| FR-015 | Sistem dapat membuat kode booking otomatis. |
| FR-016 | Admin dapat mengubah status booking. |
| FR-017 | Admin dapat mencatat pembayaran. |
| FR-018 | Sistem dapat menentukan status pembayaran. |
| FR-019 | Admin dapat melihat laporan booking. |
| FR-020 | Admin dapat melihat laporan pembayaran. |
| FR-021 | Admin dapat melihat laporan pendapatan. |
| FR-022 | User dapat logout dari aplikasi. |
| FR-023 | Customer dapat mendaftar dengan akun customer. |
| FR-024 | Customer dapat melihat katalog lapangan, fasilitas, dan harga. |
| FR-025 | Customer dapat membuat booking untuk tanggal, jadwal, dan durasi yang tersedia. |
| FR-026 | Customer dapat melihat riwayat dan membatalkan booking yang memenuhi aturan. |
| FR-027 | Customer dapat mengirim pembayaran beserta bukti transfer/QRIS. |
| FR-028 | Admin dapat menyetujui atau menolak pembayaran dan memberikan catatan. |
| FR-029 | Sistem hanya memberikan akses bukti pembayaran kepada Admin atau pemilik booking. |
| FR-030 | Sistem memberi notifikasi dalam aplikasi untuk perubahan booking/pembayaran. |
| FR-032 | Sistem menghasilkan nota, faktur, dan laporan PDF. |
| FR-033 | Admin dapat mengubah nama usaha, alamat, jam operasional, aturan pembatalan, dan persentase DP. |

## 4. Kebutuhan Nonfungsional

| ID | Kebutuhan |
|---|---|
| NFR-001 | Aplikasi dapat berjalan pada perangkat Android. |
| NFR-002 | Aplikasi menggunakan Flutter sebagai framework mobile. |
| NFR-003 | Backend menggunakan PHP REST API. |
| NFR-004 | Sistem menggunakan MySQL sebagai basis data. |
| NFR-005 | Pertukaran data menggunakan format JSON. |
| NFR-006 | Password tidak dikirim dalam response API. |
| NFR-007 | Input divalidasi sebelum diproses. |
| NFR-008 | Sistem menampilkan pesan kesalahan yang mudah dipahami. |
| NFR-009 | Sistem mencegah penyimpanan booking pada slot yang sama. |
| NFR-010 | Tampilan menyesuaikan ukuran layar Android. |
| NFR-011 | Data transaksi disimpan secara konsisten. |
| NFR-012 | Backend menggunakan prepared statement untuk query database. |

## 5. Alur Sistem

### 5.1 Alur Login

1. User membuka aplikasi.
2. User mengisi username atau email dan password.
3. User menekan tombol masuk.
4. Flutter mengirim data login ke PHP API.
5. PHP memvalidasi data ke MySQL.
6. Jika data benar, sistem mengembalikan data user dan role.
7. Flutter menampilkan dashboard sesuai role.
8. Jika data salah, sistem menampilkan pesan login gagal.

Beranda menampilkan sapaan pengguna, kartu informasi operasional, akses cepat, dan navigasi yang menyesuaikan role. Admin dapat membuka data member, lapangan, pembayaran, serta jadwal; staff berfokus pada jadwal; customer dapat mencari lapangan, membuka booking, dan mengelola profil.

### 5.2 Alur Booking

1. Customer memilih lapangan, tanggal, slot, dan durasi; Admin juga dapat membuat booking manual untuk member.
2. Sistem menampilkan ketersediaan dan menonaktifkan slot terpesan atau jam yang telah lewat.
3. API memeriksa ulang bentrok rentang waktu di dalam transaksi.
4. Jika slot sudah diambil request lain, API mengembalikan konflik; aplikasi mengosongkan pilihan dan memuat ulang jadwal.
5. Jika slot tersedia, API menghitung total harga, menyimpan booking `pending`, dan mengembalikan kode booking.
6. Customer diteruskan ke layar pembayaran; Admin melihat booking pada daftar booking.

### 5.3 Alur Pembayaran

1. Customer membuka booking dan memilih DP atau bayar penuh serta Transfer atau QRIS.
2. Customer membayar di luar aplikasi dan mengunggah bukti pembayaran.
3. API menyimpan pembayaran sebagai `pending`; Admin dapat pula mencatat transaksi tunai.
4. Admin memeriksa bukti, lalu menyetujui atau menolak dengan alasan.
5. Customer melihat status verifikasi terbaru dan alasan penolakan jika ada.
6. Penolakan dapat diikuti pengiriman pembayaran baru; catatan lama tetap menjadi histori.
7. Status total booking dihitung dari pembayaran yang telah disetujui: `belum_bayar`, `dp`, atau `lunas`.

### 5.4 Alur Booking Customer

1. Customer mendaftar atau login.
2. Customer memilih lapangan, tanggal, jadwal mulai, dan durasi.
3. Sistem memeriksa ketersediaan slot dan menampilkan status kosong, penuh, atau gagal dimuat.
4. API memeriksa ulang bentrok rentang waktu ketika booking dikirim.
5. Jika ada bentrok, aplikasi menghapus pilihan lama, menampilkan pesan, dan memuat ulang jadwal.
6. Jika tersedia, sistem membuat booking `pending` dan langsung membuka layar pembayaran.

### 5.5 Alur Pembayaran Customer

1. Customer memilih nominal DP/lunas dan metode transfer/QRIS.
2. Customer menyelesaikan pembayaran di luar aplikasi, kemudian mengunggah bukti.
3. API menyimpan pembayaran dengan status verifikasi `pending` setelah memvalidasi sisa tagihan dan bukti.
4. Admin membuka bukti melalui endpoint terautentikasi, lalu menyetujui atau menolak dengan alasan.
5. Status penolakan dan catatan Admin tampil di Booking Saya; customer dapat mengirim pembayaran baru.
6. Status total bayar dihitung dari jumlah pembayaran yang telah disetujui.

### 5.6 Alur Laporan

1. Admin membuka menu laporan.
2. Admin memilih jenis laporan.
3. Admin memilih periode.
4. Sistem mengambil data dari MySQL.
5. Sistem menampilkan hasil laporan.

## 6. Struktur Menu

```text
Login
├── Admin
│   ├── Dashboard
│   ├── Booking dan jadwal
│   ├── Member dan lapangan
│   ├── Pembayaran dan verifikasi
│   ├── Laporan dan PDF
│   └── Notifikasi dan profil
├── Staff
│   ├── Jadwal hari ini
│   └── Notifikasi dan profil
└── Customer
    ├── Katalog lapangan dan booking
    ├── Riwayat booking
    ├── Pembayaran
    └── Notifikasi dan profil
```

## 7. Status Data

### 7.1 Status Booking

- `pending`: booking telah dicatat dan belum dikonfirmasi.
- `konfirmasi`: booking telah disetujui.
- `selesai`: jadwal bermain telah selesai.
- `batal`: booking dibatalkan.

### 7.2 Status Pembayaran

- `belum_bayar`: belum ada pembayaran.
- `dp`: pembayaran sebagian.
- `lunas`: pembayaran telah selesai.

## 8. Batasan Implementasi

Aplikasi digunakan oleh pihak internal Jaya Raya Futsal Academy. Data sejarah organisasi, struktur jabatan, nama pengelola, serta alur operasional aktual harus divalidasi melalui wawancara dan dokumentasi dari pihak organisasi.

Dokumen ini merupakan rancangan kebutuhan sistem dan tidak boleh digunakan sebagai sumber fakta organisasi sebelum divalidasi.

## 9. Metode Pengembangan dan Pengujian

Metode pengembangan aplikasi menggunakan Waterfall yang terdiri dari analisis kebutuhan, perancangan, implementasi, pengujian, dan pemeliharaan.

Pengujian aplikasi menggunakan Black-box Testing untuk memeriksa fungsi berdasarkan input dan output, serta User Acceptance Testing untuk mengetahui tingkat penerimaan pengguna terhadap aplikasi.

