# Checklist Status Aplikasi Booking Futsal

## Fitur Customer

- [x] Register customer.
- [x] Login customer.
- [x] Edit profil customer.
- [x] Melihat katalog lapangan.
- [x] Menampilkan harga dan fasilitas lapangan.
- [x] Memilih tanggal booking.
- [x] Memilih jadwal booking.
- [x] Memilih durasi 1-4 jam.
- [x] Membuat booking online.
- [x] Melihat riwayat booking.
- [x] Membatalkan booking.
- [x] Mengirim pembayaran DP/pelunasan.
- [x] Upload bukti pembayaran.
- [x] Melihat notifikasi.
- [x] Mengirim kritik/saran dan melihat status/tanggapan dari Admin.
- [x] Admin membaca, membalas, dan menyelesaikan masukan pengguna.
- [x] Pengingat booking untuk jadwal besok.
- [x] Bottom navigation customer.
- [x] Validasi bentrok untuk seluruh rentang waktu durasi booking.
- [ ] Push notification Android.

## Fitur Admin dan Staff

- [x] Login Admin.
- [x] Login Staff.
- [x] Dashboard berdasarkan role.
- [x] Bottom navigation.
- [x] Kelola member.
- [x] Kelola lapangan.
- [x] Kelola booking online.
- [x] Booking offline/walk-in melalui form Admin.
- [x] Mengubah status booking.
- [x] Kelola pembayaran.
- [x] Verifikasi pembayaran customer.
- [x] Menolak pembayaran dengan catatan.
- [x] Status pending/ditolak customer mengikuti hasil verifikasi Admin dan memuat alasan penolakan.
- [x] Mencegah pembayaran ganda dan pembatalan booking yang masih memiliki pembayaran tertunda/disetujui.
- [x] Melihat notifikasi.
- [x] Preview bukti transfer dari halaman Admin melalui akses terautentikasi.
- [x] Form pembayaran Admin diperbaiki dari bottom overflow.
- [ ] Kelola akun user secara lengkap.
- [x] Kelola jam operasional dan minimal DP melalui UI Admin.
- [ ] Upload foto lapangan dan foto profil melalui UI.
- [ ] Aturan pembatalan dinamis. Teks aturan bisa disimpan di pengaturan, tetapi kebijakan API saat ini tetap menolak pembatalan pada hari-H dan masa lalu.

## UX dan Operasional

- [x] Tema gelap sporty dengan aksen lime konsisten.
- [x] Badge status booking dan verifikasi pembayaran.
- [x] Pencarian kode booking/member dan filter status pada layar Admin.
- [x] Preview foto lapangan atau placeholder pada katalog customer.
- [x] Form booking Admin menyediakan durasi 1-4 jam.
- [x] Status booking customer dimuat ulang setelah pembayaran.
- [x] Tombol pembatalan customer disembunyikan pada hari-H dan tanggal lampau.
- [ ] Upload foto lapangan dan foto profil melalui UI.

## Printout

- [x] Faktur/bukti booking.
- [x] Nota pembayaran.
- [x] Laporan booking per periode.
- [x] Laporan pendapatan.
- [x] Laporan pelanggan.
- [x] Laporan pembayaran.
- [x] PDF menggunakan format hitam-putih profesional tanpa warna aksen.
- [ ] Uji cetak pada Windows.
- [ ] Uji cetak pada Android.

## Struktur PBO

- [x] Model User.
- [x] Model Field.
- [x] Model Member.
- [x] Model Booking.
- [x] Model Schedule.
- [x] Model Payment.
- [x] Model AppNotification.
- [x] Model ReportSummary.
- [x] Model TodaySchedule.
- [x] Model FeedbackItem.
- [x] Repository authentication.
- [x] Repository profile.
- [x] Repository field.
- [x] Repository member.
- [x] Repository booking.
- [x] Repository schedule.
- [x] Repository payment.
- [x] Repository notification.
- [x] Repository report.
- [x] Repository today schedule.
- [x] Repository feedback.
- [x] Session service.
- [x] API client service.
- [x] Print service.

## Validasi Teknis

- [x] `dart analyze lib` tanpa issue.
- [x] `dart analyze lib test` tanpa issue.
- [x] `flutter test` (suite unit dan widget mencakup booking, pembayaran, feedback, notifikasi, dan cetak PDF).
- [x] PHP lint seluruh endpoint berhasil.
- [x] File debug PHP dihapus.
- [ ] Black Box runtime seluruh alur.
- [ ] UAT oleh Pimpinan.
- [ ] UAT oleh Admin/Kasir.
- [ ] UAT oleh Staff.
- [ ] UAT oleh Customer.
