# Kerangka Sistem Aplikasi Futsal

## 1. Arsitektur Sistem

Sistem menggunakan arsitektur client-server tiga lapis:

```text
Flutter Android
      |
      | HTTP/HTTPS - JSON
      v
PHP REST API
      |
      | PDO dan SQL
      v
MySQL Database
```

### 1.1 Frontend

Frontend dibuat menggunakan Flutter dan bahasa pemrograman Dart.

Tugas frontend:

- Menampilkan halaman login.
- Menampilkan dashboard.
- Menampilkan data member.
- Menampilkan data lapangan.
- Menampilkan jadwal.
- Menampilkan form booking.
- Menampilkan pembayaran.
- Menampilkan laporan.
- Melakukan validasi input.
- Mengirim request ke PHP API.
- Menampilkan response dari PHP API.

### 1.2 Backend

Backend dibuat menggunakan PHP sebagai REST API.

Tugas backend:

- Menerima request dari aplikasi Flutter.
- Memvalidasi data request.
- Melakukan autentikasi pengguna.
- Memeriksa hak akses berdasarkan role.
- Menjalankan query database.
- Mengelola proses booking.
- Mencegah double booking.
- Mengelola pembayaran.
- Menghasilkan response JSON.

### 1.3 Database

Database menggunakan MySQL.

Tabel utama:

- `users`
- `members`
- `lapangan`
- `jadwal`
- `booking`
- `pembayaran`

Relasi utama:

```text
users      1 --- N booking
users      1 --- N pembayaran
members    1 --- N booking
lapangan   1 --- N booking
jadwal     1 --- N booking
booking    1 --- 1 pembayaran
```

## 2. Struktur Folder Project

```text
project/
├── flutter_app/
│   ├── android/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/
│   │   ├── services/
│   │   ├── screens/
│   │   ├── widgets/
│   │   └── utils/
│   ├── test/
│   ├── pubspec.yaml
│   └── README.md
│
├── api/
│   ├── config.php
│   ├── login.php
│   ├── users.php
│   ├── members.php
│   ├── lapangan.php
│   ├── jadwal.php
│   ├── booking.php
│   ├── pembayaran.php
│   ├── laporan.php
│   └── tests/
│       └── api_contract_test.ps1
│
├── database/
│   ├── futsal_booking.sql
│   └── migrations/
│
├── docs/
│   ├── SRS_Aplikasi_Futsal.md
│   ├── 01_use_case_diagram.puml
│   ├── 02_activity_login.puml
│   ├── 03_activity_booking.puml
│   ├── 04_sequence_booking.puml
│   ├── 05_erd_booking.mmd
│   ├── 06_architecture.puml
│   └── 07_alur_dan_pengujian.md
│
└── README.md
```

## 3. Struktur Flutter

### 3.1 Models

Model digunakan untuk mengubah response JSON menjadi object Dart.

```text
lib/models/
├── user_model.dart
├── member_model.dart
├── lapangan_model.dart
├── jadwal_model.dart
├── booking_model.dart
└── pembayaran_model.dart
```

### 3.2 Services

Service digunakan untuk komunikasi dengan PHP REST API.

```text
lib/services/
├── api_client.dart
├── auth_service.dart
├── member_service.dart
├── lapangan_service.dart
├── jadwal_service.dart
├── booking_service.dart
├── pembayaran_service.dart
└── laporan_service.dart
```

### 3.3 Screens

Screen berisi halaman aplikasi.

```text
lib/screens/
├── login/
│   └── login_screen.dart
├── dashboard/
│   └── dashboard_screen.dart
├── member/
│   ├── member_screen.dart
│   └── member_form_screen.dart
├── lapangan/
│   ├── lapangan_screen.dart
│   └── lapangan_form_screen.dart
├── jadwal/
│   └── jadwal_screen.dart
├── booking/
│   ├── booking_screen.dart
│   ├── booking_form_screen.dart
│   └── booking_detail_screen.dart
├── pembayaran/
│   ├── pembayaran_screen.dart
│   └── pembayaran_detail_screen.dart
└── laporan/
    └── laporan_screen.dart
```

### 3.4 Widgets

Widget digunakan untuk komponen UI yang digunakan berulang.

```text
lib/widgets/
├── app_text_field.dart
├── app_button.dart
├── loading_view.dart
├── empty_view.dart
├── error_view.dart
├── member_card.dart
├── lapangan_card.dart
├── booking_card.dart
└── pembayaran_card.dart
```

### 3.5 Utils

```text
lib/utils/
├── app_theme.dart
├── app_constants.dart
├── date_formatter.dart
├── currency_formatter.dart
└── validators.dart
```

## 4. Struktur PHP REST API

### 4.1 File Konfigurasi

`config.php` berisi:

- Konfigurasi database.
- Koneksi PDO.
- Header response JSON.
- CORS.
- Fungsi response.
- Fungsi membaca request JSON.

### 4.2 Endpoint API

| Endpoint | Method | Fungsi |
|---|---|---|
| `login.php` | POST | Login pengguna |
| `users.php` | GET/POST/PUT | Pengelolaan user |
| `members.php` | GET/POST/PUT | Pengelolaan member |
| `lapangan.php` | GET/POST/PUT | Pengelolaan lapangan |
| `jadwal.php` | GET/POST/PUT | Pengelolaan jadwal |
| `booking.php` | GET/POST/PUT | Pengelolaan booking |
| `pembayaran.php` | GET/POST/PUT | Pengelolaan pembayaran |
| `laporan.php` | GET | Data laporan |

## 5. Format Response API

### 5.1 Response Berhasil

```json
{
  "success": true,
  "message": "Data berhasil dimuat",
  "data": []
}
```

### 5.2 Response Gagal

```json
{
  "success": false,
  "message": "Data tidak valid",
  "errors": {
    "nama": "Nama wajib diisi"
  }
}
```

## 6. Alur Login

```text
Flutter
  |
  | POST /login.php
  | username, password
  v
PHP API
  |
  | Validasi input
  | Query users
  v
MySQL
  |
  | Data user
  v
PHP API
  |
  | Response JSON
  v
Flutter
  |
  | Simpan session
  | Buka dashboard
```

## 7. Alur Booking

```text
Flutter mengirim data booking
          |
          v
PHP memvalidasi input
          |
          v
PHP memeriksa slot booking
          |
          +-- Slot terisi
          |      |
          |      v
          |   Response gagal
          |
          +-- Slot tersedia
                 |
                 v
             Hitung total harga
                 |
                 v
             Simpan booking
                 |
                 v
             Response berhasil
```

Pencegahan double booking dilakukan melalui:

1. Pemeriksaan slot pada PHP API.
2. Unique key MySQL:

```text
(id_lapangan, tanggal_main, id_jadwal)
```

## 8. Alur Data Aplikasi

### Login

```text
LoginScreen
    -> AuthService
    -> ApiClient
    -> login.php
    -> users
```

### Member

```text
MemberScreen
    -> MemberService
    -> ApiClient
    -> members.php
    -> members
```

### Booking

```text
BookingFormScreen
    -> BookingService
    -> ApiClient
    -> booking.php
    -> booking
```

### Pembayaran

```text
PembayaranScreen
    -> PembayaranService
    -> ApiClient
    -> pembayaran.php
    -> pembayaran
```

### Laporan

```text
LaporanScreen
    -> LaporanService
    -> ApiClient
    -> laporan.php
    -> MySQL View
```

## 9. Aturan Hak Akses

| Fitur | Admin | Staff/Kasir | Petugas |
|---|---:|---:|---:|
| Login | Ya | Ya | Ya |
| Dashboard | Ya | Ya | Ya |
| Kelola user | Ya | Tidak | Tidak |
| Kelola member | Ya | Ya | Tidak |
| Kelola lapangan | Ya | Terbatas | Tidak |
| Lihat jadwal | Ya | Ya | Ya |
| Kelola booking | Ya | Ya | Terbatas |
| Kelola pembayaran | Ya | Ya | Tidak |
| Lihat laporan | Ya | Terbatas | Tidak |
| Logout | Ya | Ya | Ya |

Hak akses petugas masih perlu disesuaikan dengan hasil wawancara.

## 10. Tahapan Implementasi

### Tahap 1: Fondasi Project

- Menyiapkan project Flutter.
- Menyiapkan folder API PHP.
- Menyiapkan database MySQL.
- Mengatur koneksi API.
- Menentukan tema aplikasi.

### Tahap 2: Autentikasi

- Membuat halaman login.
- Membuat endpoint login.
- Menyimpan session user.
- Membuat logout.
- Menerapkan role pengguna.

### Tahap 3: Master Data

- Membuat data member.
- Membuat data lapangan.
- Membuat data jadwal.
- Membuat form tambah dan edit.

### Tahap 4: Transaksi

- Membuat transaksi booking.
- Mengecek ketersediaan slot.
- Mencegah double booking.
- Membuat transaksi pembayaran.
- Mengubah status booking.

### Tahap 5: Laporan

- Membuat laporan booking.
- Membuat laporan pembayaran.
- Membuat laporan pendapatan.
- Menambahkan filter periode.

### Tahap 6: Pengujian

- Menjalankan Flutter analyzer.
- Menjalankan unit/widget test.
- Menjalankan API contract test.
- Melakukan Black-box Testing.
- Melakukan UAT kepada pengguna.

## 11. Konfigurasi Lingkungan

### Flutter

```text
Flutter SDK
Dart SDK
VSCodium
Dart Extension
Flutter Extension
```

### Backend

```text
PHP
Apache
PDO MySQL
XAMPP atau hosting PHP
```

### Database

```text
MySQL
phpMyAdmin
futsal_booking.sql
```

### Pengujian Perangkat

```text
Perangkat Android
Android SDK
USB Debugging
Jaringan yang sama dengan server lokal
```

## 12. Batasan Kerangka

Kerangka ini merupakan rancangan awal sistem. Implementasi endpoint, struktur folder final, hak akses petugas, dan detail proses operasional harus disesuaikan dengan hasil wawancara serta kebutuhan nyata Jaya Raya Futsal Academy.