# jR Futsal

Aplikasi pemesanan dan pengelolaan lapangan futsal. Aplikasi Flutter berkomunikasi dengan REST API PHP dan database MySQL.

## Persiapan backend

1. Jalankan MySQL dan web server PHP (misalnya melalui XAMPP).
2. Untuk instalasi baru, impor `../database/futsal_booking.sql` lalu `../database/seed_demo.sql`; jangan jalankan migration di atas schema baru. Untuk database lama, jalankan hanya migration yang belum pernah diterapkan secara berurutan. Sebelum migration `004_unique_customer_email_login.sql`, pastikan semua email yang sudah terisi tidak duplikat. Schema baru sudah punya tabel kritik/saran; pada database lama, jalankan `../database/migrations/005_app_feedback.sql` satu kali.
3. Letakkan folder `../api` di document root web server sehingga endpoint dapat diakses, misalnya melalui `http://localhost/futsal/api`.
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

Sesuaikan domain dan path dengan URL forwarding serta document root Laragon milikmu. Header `ngrok-skip-browser-warning` sudah dikirim pada request API, upload, dan pemuatan foto. Jika memakai Flutter Web, masukkan origin tempat web Flutter dijalankan ke `FUTSAL_CORS_ORIGINS` pada environment PHP (pisahkan beberapa origin dengan koma); API tidak lagi mengizinkan semua origin.

### Build APK Android

Untuk uji cepat di HP, buat APK debug:

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=https://domain-akun-anda.ngrok-free.dev/futsal/api
```

Untuk satu APK release universal yang memuat ABI Android umum (arm32, arm64, dan x86-64), jalankan tanpa opsi `--split-per-abi`:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://domain-akun-anda.ngrok-free.dev/futsal/api
```

File `app-release.apk` berisi library semua ABI yang didukung; Android memilih ABI sesuai perangkat saat instalasi. File hasil ada di `build/app/outputs/flutter-apk/`. Jangan kirim APK debug untuk distribusi. `flutter clean` menghapus file hasil build/cache yang dapat dibuat ulang; simpan file APK penting yang ada di dalam folder `build/` terlebih dahulu.

Di Windows, skrip build memakai alias drive sementara untuk Flutter SDK jika path SDK mengandung spasi. Folder project tetap memakai path aslinya agar Gradle dan cache Kotlin berada pada drive yang sama. Jalankan dari root repository:

```powershell
.\scripts\build_android_release.ps1 -ApiBaseUrl 'https://domain-akun-anda.ngrok-free.dev/futsal/api'
```

Atau, jika terminal sudah berada di folder `flutter_app`:

```powershell
.\scripts\build_android_release.ps1 -ApiBaseUrl 'https://domain-akun-anda.ngrok-free.dev/futsal/api'
```

Tambahkan `-Clean` jika memang ingin menghapus cache sebelum build. Ganti domain dengan URL API aktif.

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
- `.`: spesifikasi, checklist, dan dokumen pengujian.

## Dokumentasi

Lihat [SRS_Aplikasi_Futsal.md](SRS_Aplikasi_Futsal.md) untuk kebutuhan sistem dan [status_checklist.md](status_checklist.md) untuk status fitur serta hal yang masih perlu divalidasi.
Aturan menaikkan versi dan nomor build ada di [SEMVER_RELEASES.md](SEMVER_RELEASES.md).
