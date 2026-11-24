---
name: fix-flow
description: Audit dan perbaiki bug end-to-end dari Database, PHP API, hingga Flutter UI
invokable: true
---

Lakukan root-cause analysis dan perbaikan bug secara menyeluruh untuk masalah berikut:

**Masalah yang dilaporkan:**
{{{ input }}}

**Langkah kerja wajib:**
1. Baca skema tabel terkait di `database/` dan rujukan alur di `docs/07_alur_dan_pengujian.md` (jika relevan).
2. Audit kode backend di `api/` yang menangani alur ini:
   - Periksa validasi input, logika query SQL (seperti kondisi overlap jam mulai & jam selesai, filter status, atau kalkulasi total bayar).
   - Periksa handling upload file (jika terkait bukti bayar) dan format response JSON.
3. Audit kode frontend di `flutter_app/lib/`:
   - Cocokkan parsing tipe data di `models/` dengan output asli API PHP (antisipasi `type 'String' is not a subtype of type 'int'`).
   - Periksa state management, loading/error handling, dan validasi form di `repositories/` serta `screens/`.
4. Jelaskan akar penyebab bug secara singkat, lalu terapkan perbaikan pada file PHP dan Dart yang terkait.