# jR Futsal

Aplikasi pemesanan dan pengelolaan lapangan futsal. Aplikasi Flutter berkomunikasi dengan REST API PHP dan database MySQL.

## Persiapan backend

1. Jalankan MySQL dan web server PHP (misalnya melalui XAMPP).
2. Untuk instalasi baru, impor `database/futsal_booking.sql` lalu `database/seed_demo.sql`; jangan jalankan migration di atas schema baru. Untuk database lama, jalankan hanya migration yang belum pernah diterapkan secara berurutan. Sebelum migration `004_unique_customer_email_login.sql`, pastikan semua email yang sudah terisi tidak duplikat.
3. Letakkan folder `api` di document root web server sehingga endpoint dapat diakses, misalnya melalui `http://localhost/futsal/api`.
4. Secara default API memakai `127.0.0.1`, database `futsal_booking`, user `root`, dan password kosong. Atur environment server berikut untuk konfigurasi lain:

   - `FUTSAL_DB_HOST`
   - `FUTSAL_DB_NAME`
   - `FUTSAL_DB_USER`
   - `FUTSAL_DB_PASS`

5. Pastikan folder tujuan upload bukti pembayaran dapat ditulis oleh web server.

## Menjalankan aplikasi

Customer mendaftar dengan email yang valid. Saat login, customer maupun admin dapat memasukkan username atau email.

Dari folder `flutter_app`, ambil dependencies lalu jalankan aplikasi dengan URL API yang sesuai:

```sh
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2/futsal/api
```

`10.0.2.2` mengarah ke komputer host dari Android Emulator. Untuk perangkat Android fisik, ganti dengan alamat IP komputer di jaringan Wi-Fi yang sama, misalnya `http://192.168.1.10/futsal/api`. Untuk web atau desktop, gunakan alamat server yang dapat dijangkau dari perangkat tersebut. Aplikasi tidak memiliki URL API default; build harus menetapkan `API_BASE_URL` secara eksplisit.

Untuk tunnel ngrok ke Laragon, gunakan URL forwarding ngrok beserta path API, misalnya:

```powershell
flutter run --dart-define=API_BASE_URL=https://domain-akun-anda.ngrok-free.dev/futsal/api
```

Sesuaikan domain dan path dengan URL forwarding serta document root Laragon milikmu. Header `ngrok-skip-browser-warning` sudah dikirim pada request API, upload, dan pemuatan foto. Jika memakai Flutter Web, API juga mengizinkan header tersebut pada CORS preflight.

### Build APK Android

Untuk uji cepat di HP, buat APK debug:

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=https://domain-akun-anda.ngrok-free.dev/futsal/api
```

Untuk APK release yang lebih kecil, pisahkan berdasarkan arsitektur perangkat:

```powershell
flutter build apk --release --split-per-abi --dart-define=API_BASE_URL=https://domain-akun-anda.ngrok-free.dev/futsal/api
```

APK `app-arm64-v8a-release.apk` biasanya untuk HP Android 64-bit modern. File hasil ada di `build/app/outputs/flutter-apk/`. Jangan kirim APK debug untuk distribusi. `flutter clean` menghapus file hasil build/cache yang dapat dibuat ulang; simpan file APK penting yang ada di dalam folder `build/` terlebih dahulu.

### Build platform lain

- Windows: `flutter build windows --release --dart-define=API_BASE_URL=<URL_API>` (perlu Visual Studio dengan Desktop development with C++).
- Linux: `flutter build linux --release --dart-define=API_BASE_URL=<URL_API>` (jalankan build di Linux dengan paket desktop Flutter).
- Web: `flutter build web --release --dart-define=API_BASE_URL=<URL_API>`.
- iOS/iPhone: build perlu macOS dan Xcode; jalankan `flutter build ipa --release --dart-define=API_BASE_URL=<URL_API>` setelah signing disiapkan.

## Struktur repository

- `lib/screens`: layar aplikasi berdasarkan fitur dan role.
- `lib/repositories`: akses fitur ke endpoint API.
- `lib/services`: komunikasi HTTP, session, dan cetak.
- `../api`: endpoint REST PHP.
- `../database`: skema awal dan migration MySQL.
- `../docs`: spesifikasi, checklist, dan dokumen pengujian.

## Dokumentasi

Lihat `../docs/SRS_Aplikasi_Futsal.md` untuk kebutuhan sistem dan `../docs/status_checklist.md` untuk status fitur serta hal yang masih perlu divalidasi.
