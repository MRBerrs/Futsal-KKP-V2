---
name: Futsal KKP V2 - Flow & Bugfix Map
description: Peta relasi file Flutter, PHP API, dan Database untuk debugging end-to-end
alwaysApply: true
---

# Peta Alur & Pasangan File (Vertical Slices)
Setiap kali memperbaiki bug pada alur tertentu, SELALU periksa seluruh rantai filenya (Database -> PHP API -> Flutter Model -> Repository -> Screen):

1. **Alur Jadwal & Cek Bentrok (Scheduling)**:
   - Docs/Schema: `database/futsal_booking.sql`, `docs/05_erd_booking.mmd`
   - Backend: `api/jadwal.php`, `api/jadwal_hari_ini.php`, `api/booking.php`, `api/customer_booking.php`
   - Frontend: `flutter_app/lib/models/schedule.dart`, `today_schedule.dart`, `booking.dart`, `repositories/schedule_repository.dart`, `booking_repository.dart`, `screens/jadwal/`, `screens/booking/`, `screens/customer/customer_booking_screen.dart`

2. **Alur Pembayaran & Verifikasi (Payment)**:
   - Docs/Schema: `database/migrations/002_customer_booking_features.sql`, `003_payment_and_security_fixes.sql`
   - Backend: `api/customer_payment.php`, `api/pembayaran.php`, `api/verifikasi_pembayaran.php`, `api/uploads/`
   - Frontend: `flutter_app/lib/models/payment.dart`, `repositories/payment_repository.dart`, `screens/customer/customer_payment_screen.dart`, `screens/pembayaran/`

3. **Alur Auth, Role & Riwayat Customer**:
   - Backend: `api/login.php`, `api/register.php`, `api/profile.php`, `api/my_bookings.php`, `api/notifications.php`
   - Frontend: `models/user.dart`, `app_notification.dart`, `repositories/auth_repository.dart`, `my_bookings_screen.dart`

# Aturan Wajib Saat Bugfix
- **Cek Kontrak Data**: Pastikan nama key JSON yang di-`echo json_encode(...)` di PHP 100% sama dengan key di `Map<String, dynamic> json` pada `Model.fromJson()` di Flutter (termasuk tipe data `int` vs `String` dari MySQL).
- **Cek Transaksi & Status**: Pada booking & pembayaran, pastikan perubahan status di tabel `bookings` dan `payments` sinkron dan menggunakan SQL transaction jika mengubah lebih dari satu tabel.
- **Rujuk Dokumen**: Jika ragu soal alur bisnis yang seharusnya, cek `docs/07_alur_dan_pengujian.md` atau `docs/SRS_Aplikasi_Futsal.md`.
-