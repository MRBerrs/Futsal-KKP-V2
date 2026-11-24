# Alur Sistem dan Rancangan Pengujian
## Aplikasi Pengelolaan Pemesanan Lapangan Futsal

## 1. Alur Sistem

### 1.1 Alur Login

User membuka aplikasi dan mengisi username serta password. Setelah tombol login ditekan, aplikasi Flutter mengirimkan data ke PHP REST API. API memeriksa data pengguna pada tabel `users` di MySQL. Jika data benar dan akun aktif, sistem mengembalikan data pengguna beserta role. Aplikasi kemudian menampilkan dashboard. Jika data tidak sesuai, aplikasi menampilkan pesan bahwa username atau password salah.

### 1.2 Alur Dashboard

Dashboard menampilkan informasi ringkas mengenai operasional futsal, seperti jumlah booking, data lapangan, pembayaran, dan menu pengelolaan. Menu yang ditampilkan dapat disesuaikan dengan role pengguna yang sedang login.

### 1.3 Alur Pengelolaan Member

Admin membuka menu member. Sistem mengambil data member dari tabel `members` dan menampilkannya dalam bentuk daftar. Admin dapat menambah dan mengubah data member. Data yang dimasukkan divalidasi sebelum dikirim ke API. Sistem menyimpan data apabila seluruh input valid. Staff tidak memiliki akses ke menu member.

### 1.4 Alur Pengelolaan Lapangan

Admin membuka menu lapangan. Sistem menampilkan kode lapangan, nama lapangan, jenis lantai, harga per jam, kapasitas, dan status. Admin dapat menambah atau mengubah data lapangan. Lapangan yang sedang tidak digunakan dapat diberi status maintenance atau tidak aktif.

### 1.5 Alur Jadwal Lapangan

User membuka menu jadwal dan memilih tanggal. Sistem mengambil data lapangan, slot jadwal, dan booking pada tanggal tersebut. Setiap slot ditampilkan dengan status tersedia atau terpesan. Data ini digunakan sebagai acuan sebelum membuat booking.

### 1.6 Alur Booking

Admin memilih menu booking, tanggal bermain, member, lapangan, dan slot jadwal. Sistem memeriksa apakah kombinasi lapangan, tanggal, dan jadwal sudah digunakan. Jika slot telah terisi, sistem menolak proses booking. Jika slot tersedia, sistem menghitung total harga dan menyimpan booking dengan status `pending`. Staff tidak memiliki akses untuk membuat atau mengubah booking.

Pencegahan double booking dilakukan melalui dua lapisan, yaitu pengecekan pada PHP API dan unique key pada database MySQL dengan kombinasi `id_lapangan`, `tanggal_main`, dan `id_jadwal`.

### 1.7 Alur Pembayaran

Admin memilih booking yang akan dibayar, memasukkan jumlah pembayaran, memilih metode pembayaran, kemudian menyimpan transaksi. Sistem menentukan status pembayaran berdasarkan jumlah yang dibayarkan. Status dapat berupa `belum_bayar`, `dp`, atau `lunas`. Staff tidak memiliki akses untuk mencatat pembayaran.

### 1.8 Alur Laporan

Admin memilih jenis laporan dan periode. API mengambil data transaksi dari MySQL menggunakan query atau view yang telah disiapkan. Hasil laporan dikirim dalam format JSON dan ditampilkan pada aplikasi Flutter.

## 2. Rancangan Pengujian Black-box

Pengujian Black-box dilakukan dengan menguji fungsi berdasarkan input dan output tanpa melihat kode internal aplikasi.

| ID | Fitur | Skenario Pengujian | Input | Hasil yang Diharapkan |
|---|---|---|---|---|
| BB-001 | Login | Data benar | Username dan password valid | Dashboard ditampilkan |
| BB-002 | Login | Password salah | Password tidak valid | Pesan login gagal ditampilkan |
| BB-003 | Login | Input kosong | Username atau password kosong | Validasi input ditampilkan |
| BB-004 | Hak akses | Staff membuka member | Token staff dan request member | Akses ditolak |
| BB-005 | Member | Admin menambah data valid | Data member lengkap | Data berhasil disimpan |
| BB-006 | Member | Admin menambah data tidak lengkap | Nama atau nomor telepon kosong | Data ditolak dan pesan validasi ditampilkan |
| BB-007 | Lapangan | Membuka data lapangan | Menekan menu lapangan | Daftar lapangan ditampilkan |
| BB-008 | Jadwal | Melihat slot | Memilih tanggal | Slot jadwal ditampilkan |
| BB-009 | Booking | Admin membuat booking pada slot tersedia | Data booking valid | Booking berhasil disimpan |
| BB-010 | Booking | Slot sudah terpesan | Lapangan, tanggal, dan jadwal sama | Booking ditolak |
| BB-011 | Pembayaran | Admin mencatat pembayaran valid | Booking, jumlah, dan metode valid | Pembayaran berhasil disimpan |
| BB-012 | Laporan | Periode valid | Periode tanggal atau bulan | Laporan ditampilkan |
| BB-013 | Logout | Menekan logout | Konfirmasi logout | User kembali ke login |

## 3. Rancangan User Acceptance Testing

UAT dilakukan kepada calon pengguna aplikasi, seperti pengelola, admin, kasir, atau petugas yang ditunjuk oleh Jaya Raya Futsal Academy. Responden mencoba aplikasi berdasarkan skenario penggunaan, kemudian memberikan penilaian.

### 3.1 Skala Penilaian

| Skor | Keterangan |
|---|---|
| 1 | Sangat Tidak Setuju |
| 2 | Tidak Setuju |
| 3 | Cukup |
| 4 | Setuju |
| 5 | Sangat Setuju |

### 3.2 Pernyataan UAT

| No | Pernyataan |
|---|---|
| 1 | Aplikasi mudah dipahami oleh pengguna. |
| 2 | Proses login mudah dilakukan. |
| 3 | Informasi lapangan mudah ditemukan. |
| 4 | Informasi jadwal mudah dipahami. |
| 5 | Proses pencatatan booking lebih mudah dilakukan. |
| 6 | Sistem membantu mengurangi kesalahan pencatatan jadwal. |
| 7 | Proses pencatatan pembayaran mudah dilakukan. |
| 8 | Informasi booking dan pembayaran mudah dicari. |
| 9 | Laporan yang ditampilkan sesuai dengan kebutuhan pengguna. |
| 10 | Aplikasi layak digunakan untuk membantu operasional futsal. |

### 3.3 Rumus UAT

```text
Persentase = (Total skor diperoleh / Total skor maksimal) x 100%
```

### 3.4 Interpretasi Nilai

| Persentase | Interpretasi |
|---|---|
| 81% - 100% | Sangat Baik |
| 61% - 80% | Baik |
| 41% - 60% | Cukup |
| 21% - 40% | Kurang |
| 0% - 20% | Sangat Kurang |

## 4. Catatan Validasi Lapangan

Bagian berikut harus diisi berdasarkan hasil wawancara dan dokumentasi resmi:

- Tahun berdiri Jaya Raya Futsal Academy.
- Sejarah perkembangan organisasi.
- Nama pimpinan atau pengelola.
- Struktur organisasi yang berlaku.
- Tugas admin atau kasir.
- Tugas petugas lapangan.
- Alur booking yang berjalan saat ini.
- Media pencatatan yang digunakan sebelum aplikasi.
- Kendala operasional yang benar-benar terjadi.
