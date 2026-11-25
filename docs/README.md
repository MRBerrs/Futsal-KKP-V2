# Jaya Raya Futsal Booking

Aplikasi pemesanan lapangan futsal dengan aplikasi Flutter, REST API PHP, dan MySQL.

## Isi repository

```text
api/                 Adapter REST publik dan kode PHP berorientasi objek
database/            Skema awal, migration, dan data demo opsional
docs/                Spesifikasi, diagram, pengujian, dan kesiapan rilis
scripts/             Utilitas smoke check yang aman untuk environment lokal
flutter_app/          Aplikasi Flutter Android dan desktop
```

API endpoint saat ini berada langsung di `api/` karena setiap file PHP merupakan URL publik yang dipanggil Flutter, misalnya `login.php` dan `customer_booking.php`. File `config.php` memuat helper koneksi, respons JSON, autentikasi token, dan pemeriksaan role. Daftar endpoint ada di [dokumentasi API](API.md).

## Menyiapkan development lokal

1. Siapkan PHP dengan PDO MySQL, MySQL, dan Flutter SDK.
2. Untuk instalasi baru, impor **hanya** `database/futsal_booking.sql`; file itu membuat dan memilih satu database bernama `futsal_booking`.
3. Untuk pengujian lokal saja, setelah itu impor `database/seed_demo.sql`. File seed hanya memakai `USE futsal_booking` dan tidak membuat database baru. Akun customer dummy: `dummy_andi` atau `dummy_bela`, password `DemoFutsal123!`. Jangan impor seed demo ke production.
4. Jangan jalankan file di `database/migrations/` setelah impor skema fresh. Untuk database lama, jalankan migrasi yang memang belum pernah diterapkan secara berurutan. Migrasi `005_app_feedback.sql` diperlukan satu kali jika database belum memiliki tabel `app_feedback`.
5. Atur environment PHP `FUTSAL_DB_HOST`, `FUTSAL_DB_NAME`, `FUTSAL_DB_USER`, dan `FUTSAL_DB_PASS`. Pastikan `FUTSAL_DB_NAME=futsal_booking`. Default lokal: `127.0.0.1`, `futsal_booking`, `root`, dan password kosong.
6. Sajikan folder `api/` melalui Apache/PHP. Upload bukti pembayaran memerlukan izin tulis pada `api/uploads/payments/`.
7. Dari `flutter_app/`, jalankan `flutter pub get`, lalu jalankan:

   ```sh
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2/futsal/api
   ```

   `10.0.2.2` dipakai Android Emulator untuk mengakses komputer host. Ganti alamat untuk perangkat fisik.

## Build Android production

Production harus memakai HTTPS dan URL API server yang sebenarnya. Siapkan keystore Android dan file lokal `flutter_app/android/key.properties` berdasarkan variabel `storeFile`, `storePassword`, `keyAlias`, dan `keyPassword`. Isi `storeFile` sebagai path relatif ke `flutter_app/android` atau absolute path. File properties dan keystore diabaikan Git.

```sh
cd flutter_app
flutter build appbundle --release --dart-define=API_BASE_URL=https://domain-anda/api
```

Rilis aplikasi saat ini memakai `applicationId` `com.example.futsal_app`; jangan ubah ID tersebut untuk pembaruan karena Android akan menganggap ID baru sebagai aplikasi terpisah. Pertahankan juga keystore rilis yang sama agar APK baru dapat dipasang di atas versi sebelumnya.

Versi aplikasi mengikuti SemVer (`MAJOR.MINOR.PATCH`) dengan `+BUILD` untuk `versionCode` Android. Lihat [kebijakan versi dan rilis](SEMVER_RELEASES.md) sebelum menentukan versi berikutnya.

## Dokumen penting

- [API dan format endpoint](API.md)
- [Panduan aplikasi Flutter](FLUTTER_APP.md)
- [Kesiapan production dan checklist rilis](PRODUCTION_READINESS.md)
- [Kebijakan versi SemVer dan rilis Android](SEMVER_RELEASES.md)
- [Spesifikasi kebutuhan](SRS_Aplikasi_Futsal.md)
- [Status fitur](status_checklist.md)
- [Skenario black-box](laporan_blackbox_testing.md)

Smoke check login manual tersedia di `scripts/login-smoke.ps1`. Set `FUTSAL_API_URL` dan `FUTSAL_TEST_USERNAME`, lalu jalankan dari PowerShell; gunakan akun uji non-production.
