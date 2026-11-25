# Production Readiness

Target rilis: production. Status saat ini: **NO-GO** sampai semua blocker bertanda **Wajib** ditutup dan skenario transaksi utama sudah diuji pada server production-like. Checklist ini memisahkan perubahan kode dari akses/keputusan yang harus disediakan pengelola aplikasi.

## Wajib sebelum build/publikasi

- [ ] Tentukan domain API production dan pasang TLS/HTTPS valid.
- [ ] Jalankan build dengan `--dart-define=API_BASE_URL=https://<domain>/api`; aplikasi sekarang sengaja tidak punya fallback alamat LAN.
- [ ] Ganti `applicationId` `com.example.futsal_app` di `flutter_app/android/app/build.gradle.kts` ke ID final yang unik sebelum rilis pertama.
- [ ] Buat keystore release dan `flutter_app/android/key.properties` dengan `storeFile`, `storePassword`, `keyAlias`, dan `keyPassword`. Simpan cadangan aman di luar komputer build. Jangan commit file atau kirim kredensial ke chat.
- [ ] Siapkan PHP production dengan `pdo_mysql` dan `fileinfo`, serta MySQL versi yang mendukung sintaks skema/migration.
- [ ] Buat user database khusus production dengan password kuat dan hak minimum. Set `FUTSAL_DB_HOST`, `FUTSAL_DB_NAME`, `FUTSAL_DB_USER`, `FUTSAL_DB_PASS` pada environment PHP.
- [ ] Set `FUTSAL_APP_ENV=production` dan isi `FUTSAL_CORS_ORIGINS` hanya dengan origin web resmi yang dipakai (jika Flutter Web digunakan).
- [ ] Buat akun Admin production dengan `php api/cli/create_admin.php` dan password unik; jangan impor seed demo atau memakai kredensial demo. Nonaktifkan akun demo jika pernah diimpor.
- [ ] Backup database sebelum migration, jalankan migration yang belum diterapkan satu kali sesuai urutan, lalu verifikasi skema.
- [ ] Beri izin tulis hanya pada `api/uploads/payments/`; pastikan web server menolak akses langsung ke `/uploads/` (aturan Apache sudah disertakan; server lain perlu aturan setara). Endpoint `payment_proof.php` hanya melayani admin atau pemilik booking.
- [ ] Uji login, booking bentrok, upload pembayaran, persetujuan/penolakan, pembatalan, laporan, dan cetak dari aplikasi release di jaringan target.
- [ ] Pastikan backup terjadwal dan prosedur restore tersedia.

## Sudah disiapkan di repository

- Database API dapat dikonfigurasi melalui environment server dan detail koneksi gagal tidak dikirim ke klien.
- Percobaan login dibatasi per kombinasi alamat jaringan dan identitas; origin CORS dibatasi ke allowlist dan konfigurasi DB production menolak user `root` atau password kosong.
- URL API tidak lagi memiliki default IP lokal; konfigurasi terlupa menghasilkan pesan yang jelas saat request.
- HTTP cleartext hanya diizinkan untuk build Android debug; build release memakai kebijakan HTTPS Android.
- Release Android tidak lagi memakai debug signing key dan membaca signing values dari `android/key.properties`.
- File keystore lokal, konfigurasi environment, upload runtime, dan output build dikecualikan dari Git.
- Dokumentasi project dan endpoint API menjelaskan susunan project dan alur setup.

## Validasi teknis sebelum serah rilis

Jalankan dari folder `flutter_app` setelah URL API dan key release tersedia:

```sh
flutter analyze
flutter test
flutter build appbundle --release --dart-define=API_BASE_URL=https://<domain>/api
```

Jalankan lint PHP pada seluruh endpoint di mesin yang punya PHP CLI:

```sh
Get-ChildItem ..\api -Filter *.php | ForEach-Object { php -l $_.FullName }
```

Build yang sukses hanya membuktikan kompilasi dan signing. Itu belum menggantikan uji end-to-end terhadap database, upload, dan perilaku role.

## Risiko produk yang masih perlu keputusan/penanganan

- File bukti disimpan di disk lokal server; pastikan aturan penolakan akses langsung benar-benar berlaku di web server production. Untuk hosting multi-server, pindahkan ke object storage privat.
- Pembuatan booking online dan walk-in memakai transaksi serta row lock pada lapangan. Pastikan tabel MySQL menggunakan InnoDB dan jalankan uji request bersamaan pada database production-like.
- API belum memiliki rate limit login. Tambahkan limit pada web server atau middleware sebelum membuka endpoint ke internet.
- Android package ID masih ID template dan belum bisa dipublikasikan sebagai identitas brand final tanpa keputusan pemilik.
- UAT lapangan dan pemeriksaan cetak di perangkat target tetap membutuhkan akses perangkat serta server production-like.
