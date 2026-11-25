# Alur Sistem dan Rancangan Pengujian
## Aplikasi Pengelolaan Pemesanan Lapangan Futsal

## 1. Alur Sistem

### 1.1 Alur Login

User membuka aplikasi dan mengisi username atau email beserta password. Flutter mengirim data ke PHP REST API. API memeriksa akun aktif pada tabel `users`; jika cocok, API membuat token dan mengembalikan role user. Aplikasi membuka beranda sesuai role. Jika API tidak dapat dihubungi, aplikasi menampilkan pesan koneksi dan anjuran menghubungi Admin.

### 1.2 Alur Dashboard

Beranda aplikasi menampilkan sapaan, nama, dan role pengguna, lalu kartu "Operasional hari ini" dan daftar akses cepat yang disesuaikan dengan role. Admin mendapat akses ke member, lapangan, pembayaran, dan jadwal; staff mendapat akses jadwal; customer mendapat akses pencarian lapangan, booking saya, dan profil. Tombol pengaturan hanya tampil untuk admin, sedangkan notifikasi dan keluar tersedia sesuai sesi. Navigasi bawah juga berubah mengikuti role. Rancangan beranda pada dokumen ini mengikuti susunan yang ditampilkan oleh `DashboardScreen`.

### 1.3 Alur Pengelolaan Member

Admin membuka menu member. Sistem mengambil data member dari tabel `members` dan menampilkannya dalam bentuk daftar. Admin dapat menambah dan mengubah data member. Data yang dimasukkan divalidasi sebelum dikirim ke API. Sistem menyimpan data apabila seluruh input valid. Staff tidak memiliki akses ke menu member.

### 1.4 Alur Pengelolaan Lapangan

Admin membuka menu lapangan. Sistem menampilkan kode lapangan, nama lapangan, jenis lantai, harga per jam, kapasitas, dan status. Admin dapat menambah atau mengubah data lapangan. Lapangan yang sedang tidak digunakan dapat diberi status maintenance atau tidak aktif.

### 1.5 Alur Jadwal Lapangan

User memilih lapangan dan tanggal. Sistem mengambil slot dan menghitung bentrok berdasarkan rentang waktu booking. Slot terpesan dan jam yang telah lewat dinonaktifkan. Jika jadwal belum tersedia atau seluruh slot tidak bisa dipilih, layar menampilkan keterangan dan pilihan muat ulang atau mengganti tanggal.

### 1.6 Alur Booking

Admin dapat membuat booking manual dengan memilih tanggal, member, lapangan, slot, dan durasi. Customer memilih lapangan, tanggal, slot, dan durasi dari katalog. Untuk kedua alur, API memeriksa ulang rentang waktu di dalam transaksi. Jika slot telah diambil oleh request lain, API mengembalikan HTTP 409; customer melihat pesan slot tidak tersedia dan jadwal dimuat ulang. Jika slot tersedia, sistem menghitung harga dan menyimpan booking `pending`. Booking customer lalu diteruskan langsung ke layar pembayaran.

Pencegahan double booking dilakukan di PHP API dengan transaksi dan penguncian data booking, lalu memeriksa irisan waktu pada lapangan dan tanggal yang sama. Index `idx_booking_slot_check` membantu pencarian booking terkait; index ini bukan unique key karena booking berdurasi lebih dari satu jam dan bentroknya ditentukan oleh rentang waktu.

### 1.7 Alur Pembayaran

Admin dapat mencatat pembayaran tunai atau memverifikasi bukti customer. Customer memilih nominal DP/lunas, membayar lewat transfer atau QRIS di luar aplikasi, lalu mengunggah bukti. Pembayaran menunggu verifikasi Admin. Jika ditolak, alasan tampil di Booking Saya dan customer dapat mengirim pembayaran baru. Satu booking memiliki nol atau banyak catatan pembayaran. Status total customer dihitung dari jumlah pembayaran yang disetujui: `belum_bayar`, `dp`, atau `lunas`.

### 1.8 Alur Laporan

Admin memilih jenis laporan dan periode. API mengambil data transaksi dari MySQL menggunakan query atau view yang telah disiapkan. Hasil laporan dikirim dalam format JSON dan ditampilkan pada aplikasi Flutter. Saat admin memilih cetak, `PrintService` membentuk dokumen PDF sesuai jenis laporan, lalu membuka pratinjau sistem untuk dicetak atau disimpan. Proses yang sama dipakai untuk nota pembayaran dan faktur booking.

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
| BB-014 | PDF | Mencetak laporan atau nota | Data dan periode valid | PDF terbentuk dan pratinjau cetak dibuka |
| BB-015 | Booking customer | Slot bentrok saat submit | Booking lain mengambil slot lebih dulu | Pesan konflik tampil, pilihan lama dibersihkan, jadwal dimuat ulang |
| BB-016 | Verifikasi pembayaran | Admin menolak bukti | Status `pending` dan alasan penolakan | Customer melihat `ditolak`, alasan, dan opsi mengirim ulang |
| BB-017 | Pembayaran bertahap | Membayar DP lalu pelunasan | Dua pembayaran untuk satu booking | Kedua catatan terhubung ke booking yang sama; total status diperbarui |
| BB-018 | Operasional 24 jam | Admin mengaktifkan Buka 24 Jam | Jam buka dan tutup NULL | Slot tidak dibatasi jam operasional |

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
