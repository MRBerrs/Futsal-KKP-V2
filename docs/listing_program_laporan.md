# Listing Program Fitur Laporan

Dokumen ini berisi potongan kode inti untuk menjelaskan fitur laporan pada aplikasi jR Futsal. Kode disusun mengikuti alur dari pemilihan periode, pengambilan data melalui API, sampai pembentukan PDF.

> Catatan: PDF dibentuk di aplikasi Flutter. API PHP mengirimkan data laporan dalam format JSON.

## Listing 4.1 Pemformatan Periode dan Pemanggilan Ringkasan Laporan

Potongan ini mengubah tanggal pilihan menjadi format `YYYY-MM-DD`, lalu meminta ringkasan laporan untuk tanggal awal dan akhir.

```dart
String _date(DateTime value) => value.toIso8601String().substring(0, 10);

Future<ReportSummary> _loadReport() => _repository.getSummary(
      from: _date(_from),
      to: _date(_to),
    );
```

**Sumber:** `flutter_app/lib/screens/laporan/laporan_screen.dart`

## Listing 4.2 Pengambilan Data Laporan melalui Repository

Repository memisahkan komunikasi HTTP dari tampilan. Ringkasan dikirim ke `laporan.php`, sedangkan data rinci—seperti booking dan pembayaran—dikirim ke `laporan_detail.php`.

```dart
Future<ReportSummary> getSummary({
  required String from,
  required String to,
}) async {
  final response = await _client.request('laporan.php', query: {
    'dari': from,
    'sampai': to,
  });
  return ReportSummary.fromJson(
    Map<String, dynamic>.from(response['data'] as Map),
  );
}

Future<List<Map<String, dynamic>>> getDetail({
  required String type,
  required String from,
  required String to,
}) async {
  final response = await _client.request('laporan_detail.php', query: {
    'jenis': type,
    'dari': from,
    'sampai': to,
  });
  final data = response['data'] as List? ?? [];
  return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
}
```

**Sumber:** `flutter_app/lib/repositories/report_repository.dart`

## Listing 4.3 Validasi Hak Akses dan Query Ringkasan Booking

API hanya mengizinkan Admin membuka laporan. Query memakai parameter terikat (`:dari` dan `:sampai`) untuk mengambil jumlah dan nilai booking dalam periode pilihan, serta mengabaikan booking yang dibatalkan.

```php
AuthService::requireRole(['admin']);
if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    ApiResponse::json(false, 'Method tidak diizinkan', null, 405);
}

$from = $_GET['dari'] ?? date('Y-m-01');
$to = $_GET['sampai'] ?? date('Y-m-d');

$bookingStatement = Database::connection()->prepare(
    "SELECT COUNT(*) AS total_booking,
            COALESCE(SUM(total_harga), 0) AS nilai_booking
     FROM booking
     WHERE tanggal_main BETWEEN :dari AND :sampai
       AND status <> 'batal'"
);
$bookingStatement->execute(['dari' => $from, 'sampai' => $to]);
$booking = $bookingStatement->fetch();
```

**Sumber:** `api/src/Controllers/ReportController.php`

## Listing 4.4 Validasi Periode dan Query Detail Booking

Sebelum mengambil data rinci, API memeriksa format tanggal dan memastikan tanggal awal tidak melewati tanggal akhir. Setelah itu API mengambil booking beserta nama member, nama lapangan, dan jadwal.

```php
$fromDate = DateTime::createFromFormat('Y-m-d', $from);
$toDate = DateTime::createFromFormat('Y-m-d', $to);
if (!$fromDate || !$toDate ||
    $fromDate->format('Y-m-d') !== $from ||
    $toDate->format('Y-m-d') !== $to || $from > $to) {
    ApiResponse::json(false, 'Periode laporan tidak valid', null, 422);
}

if ($type === 'booking') {
    $statement = Database::connection()->prepare(
        'SELECT b.kode_booking, m.nama AS nama_member,
                l.nama AS nama_lapangan, b.tanggal_main,
                j.jam_mulai, j.jam_selesai, b.durasi_jam,
                b.total_harga, b.status, b.sumber
         FROM booking b
         INNER JOIN members m ON m.id = b.member_id
         INNER JOIN lapangan l ON l.id = b.lapangan_id
         INNER JOIN jadwal j ON j.id = b.jadwal_id
         WHERE b.tanggal_main BETWEEN :dari AND :sampai
         ORDER BY b.tanggal_main DESC, j.jam_mulai ASC'
    );
    $statement->execute(['dari' => $from, 'sampai' => $to]);
    ApiResponse::json(
        true,
        'Laporan booking berhasil dimuat',
        $statement->fetchAll(),
    );
}
```

**Sumber:** `api/src/Controllers/ReportDetailController.php`

## Listing 4.5 Meminta Pratinjau Laporan Booking

Saat Admin menekan tombol cetak booking, aplikasi meminta data rinci sesuai periode yang sedang dipilih. Data lalu diteruskan ke layanan cetak.

```dart
Future<void> _printBookings() async {
  try {
    final bookings = await _repository.getDetail(
      type: 'booking',
      from: _date(_from),
      to: _date(_to),
    );
    await PrintService.previewBookingReport(
      bookings,
      '${_date(_from)} s.d. ${_date(_to)}',
    );
  } catch (error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
      ),
    );
  }
}
```

**Sumber:** `flutter_app/lib/screens/laporan/laporan_screen.dart`

## Listing 4.6 Membentuk PDF Laporan Booking

Layanan cetak membuka pratinjau sistem. Fungsi generator menyusun judul, periode, dan tabel data booking menjadi byte PDF.

```dart
static Future<void> previewBookingReport(
  List<Map<String, dynamic>> bookings,
  String period,
) async {
  await Printing.layoutPdf(
    onLayout: (_) => generateBookingReportPdf(bookings, period),
    name: 'laporan-booking.pdf',
  );
}

static Future<Uint8List> generateBookingReportPdf(
  List<Map<String, dynamic>> bookings,
  String period,
) async {
  final document = _document('LAPORAN BOOKING');
  document.addPage(pw.MultiPage(
    build: (_) => [
      _header('LAPORAN BOOKING', period),
      pw.TableHelper.fromTextArray(
        headers: const ['Kode', 'Member', 'Lapangan', 'Tanggal', 'Status'],
        data: bookings
            .map((item) => [
                  item['kode_booking'] ?? '-',
                  item['nama_member'] ?? '-',
                  item['nama_lapangan'] ?? '-',
                  item['tanggal_main'] ?? '-',
                  item['status'] ?? '-',
                ])
            .toList(),
      ),
    ],
  ));
  return document.save();
}
```

**Sumber:** `flutter_app/lib/services/print_service.dart`

## Cara Memindahkan ke Microsoft Word

Salin judul, potongan kode, dan keterangan sumber untuk setiap listing yang dipakai. Gunakan font monospace seperti Consolas ukuran 9–10 pt pada kode, lalu sesuaikan nomor `Listing 4.x` dengan aturan penomoran laporan kampus. Kalau jumlah listing harus dibatasi, prioritaskan Listing 4.1, 4.3, 4.5, dan 4.6.
