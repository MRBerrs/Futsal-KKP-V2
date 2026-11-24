---
name: Flutter App Rules
description: Konvensi kode dan arsitektur untuk frontend Flutter
globs: ["flutter_app/lib/**/*.dart"]
---

# Flutter Coding Rules
- **Architecture**: Pertahankan pemisahan layer. UI di `screens/` dilarang memanggil HTTP request langsung; semua komunikasi ke `api/*.php` wajib lewat `repositories/`.
- **Models**: Setiap perubahan field dari API PHP wajib diperbarui di `lib/models/` dengan null-safety yang ketat.
- **Verification**: Setelah mengubah kode Dart, jalankan `cd flutter_app && flutter analyze` untuk memastikan tidak ada warning/error tipe data.
-