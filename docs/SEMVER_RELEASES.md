# Kebijakan Versi dan Rilis

Aplikasi memakai Semantic Versioning dengan nomor build Android terpisah:

```text
MAJOR.MINOR.PATCH[-PRERELEASE]+BUILD
```

Metadata project disiapkan untuk build `1.7.2+8`: versi SemVer `1.7.2` dan nomor build Android `8`.

## Memilih perubahan versi

- **MAJOR** naik untuk perubahan yang tidak kompatibel dengan versi sebelumnya, misalnya perubahan skema database atau API lama dihapus. Reset MINOR dan PATCH ke `0`: `1.9.3` menjadi `2.0.0`.
- **MINOR** naik saat menambahkan fitur yang tetap kompatibel. Reset PATCH ke `0`: `1.9.3` menjadi `1.10.0`.
- **PATCH** naik untuk perbaikan bug tanpa fitur baru: `1.7.2` menjadi `1.7.3`.

## Versi prarilis

Tambahkan label setelah tanda hubung untuk versi yang belum final:

- `1.7.0-alpha`
- `1.7.0-beta.2`
- `1.7.0-rc.1`

Naikkan nomor prarilis saat menerbitkan kandidat berikutnya, lalu hapus label saat versi stabil dirilis, misalnya `1.7.0-rc.1` menjadi `1.7.0`.

## Nomor build Android

Angka setelah tanda `+` adalah `versionCode` Android. Angka ini berbeda dari MAJOR, MINOR, dan PATCH, dan harus selalu naik untuk setiap APK yang dibagikan agar Android mengizinkan instalasi di atas versi terpasang. Jangan mengulang atau menurunkan nomor ini, termasuk saat versi SemVer berpindah ke alpha, beta, atau release candidate.

Contoh urutan rilis project:

| Perubahan | `pubspec.yaml` |
| --- | --- |
| Build project saat ini | `1.7.2+8` |
| Perbaikan bug berikutnya | `1.7.3+9` |
| Fitur kompatibel berikutnya | `1.8.0+10` |
| Perubahan breaking berikutnya | `2.0.0+11` |
| Prarilis fitur berikutnya | `1.8.0-beta.1+10` |

Nomor build tetap berurutan menurut publikasi; sesuaikan contoh jika beberapa build prarilis sudah memakai nomor tersebut.

## Berkas yang diperbarui setiap rilis

1. Ubah `version` di `flutter_app/pubspec.yaml`.
2. Samakan `latest_version` dan `latest_build` pada `api/app_update.php`. `latest_version` berisi versi SemVer tanpa `+BUILD`; `latest_build` berisi angka setelah `+`.
3. Perbarui changelog di `flutter_app/lib/services/app_release_notes.dart` dan endpoint updater.
4. Setelah APK diunggah ke HTTPS, isi `download_url` di endpoint updater dan deploy file API tersebut.
5. Pertahankan `applicationId` dan keystore rilis yang sama agar pengguna dapat memasang versi baru di atas versi lama.
6. Buat satu APK universal dari folder `flutter_app`:

   ```powershell
   flutter build apk --release --dart-define=API_BASE_URL=https://domain-anda/api
   ```

   Jangan tambahkan `--split-per-abi` untuk rilis universal. Flutter menyertakan ABI yang didukung dalam satu APK; Android memilih library yang sesuai dengan perangkat.
