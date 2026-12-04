import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

const _businessAddress =
    'Jl. Raya Inpres No. 35, Batu Ampar, Kramat Jati, Jakarta Timur';

class PrintMetadata {
  const PrintMetadata({
    this.businessName = 'Jaya Raya Futsal Academy',
    this.address = _businessAddress,
    this.city = 'Jakarta',
    this.responsibleName = 'Siska',
    this.responsibleRole = 'Admin',
    this.logoBytes,
  });

  final String businessName;
  final String address;
  final String city;
  final String responsibleName;
  final String responsibleRole;
  final Uint8List? logoBytes;
}

class PrintService {
  static const _ink = PdfColors.black;
  static const _reportMaxPages = 500;
  static const _reportPageMargin = pw.EdgeInsets.fromLTRB(25, 16, 25, 16);
  static Future<Uint8List?>? _logoFuture;

  static Future<Uint8List?> _loadLogo() => _logoFuture ??= _loadLogoAsset();

  static Future<Uint8List?> _loadLogoAsset() async {
    try {
      final data = await rootBundle.load('assets/branding/jr_futsal_print.jpg');
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  static Future<PrintMetadata> _withLogo(PrintMetadata metadata) async {
    if (metadata.logoBytes != null) return metadata;
    final logoBytes = await _loadLogo();
    if (logoBytes == null) return metadata;
    return PrintMetadata(
      businessName: metadata.businessName,
      address: metadata.address,
      city: metadata.city,
      responsibleName: metadata.responsibleName,
      responsibleRole: metadata.responsibleRole,
      logoBytes: logoBytes,
    );
  }

  static Future<PrintMetadata> _loadMetadata() async {
    final preferences = await SharedPreferences.getInstance();
    var businessName = preferences.getString('nama_usaha')?.trim();
    try {
      final response = await ApiClient().request('settings.php');
      final settings = Map<String, dynamic>.from(response['data'] as Map);
      final remoteName = settings['nama_usaha']?.toString().trim() ?? '';
      if (remoteName.isNotEmpty) businessName = remoteName;
      await preferences.setString('nama_usaha', businessName ?? '');
    } catch (_) {
      // Printing can continue with cached business information when offline.
    }
    return PrintMetadata(
      businessName: businessName?.isNotEmpty == true
          ? businessName!
          : 'Jaya Raya Futsal Academy',
      address: _businessAddress,
      city: 'Jakarta',
      responsibleName: 'Siska',
      responsibleRole: 'Admin',
    );
  }

  static Future<void> previewPdfBytes(
    Uint8List bytes, {
    String name = 'bukti-pembayaran.pdf',
  }) async {
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: name,
    );
  }

  static Future<void> previewPayment(Map<String, dynamic> payment) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generatePaymentPdf(payment, metadata: metadata),
      name: 'nota-pembayaran-${payment['kode_booking'] ?? 'booking'}.pdf',
    );
  }

  static Future<void> previewInvoice(Map<String, dynamic> booking) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generateInvoicePdf(booking, metadata: metadata),
      name: 'faktur-${booking['kode_booking'] ?? 'booking'}.pdf',
    );
  }

  static Future<void> previewBookingReport(
    List<Map<String, dynamic>> bookings,
    String period,
  ) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generateBookingReportPdf(
        bookings,
        period,
        metadata: metadata,
      ),
      name: 'laporan-booking.pdf',
    );
  }

  static Future<void> previewRevenueReport(
    Map<String, dynamic> report,
    String period,
  ) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generateRevenueReportPdf(
        report,
        period,
        metadata: metadata,
      ),
      name: 'laporan-pendapatan.pdf',
    );
  }

  static Future<Uint8List> generatePaymentPdf(
    Map<String, dynamic> payment, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    final document = _document('NOTA PEMBAYARAN', documentMetadata);
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      build: (_) => _receiptBody('NOTA PEMBAYARAN', documentMetadata, [
        ['No. Transaksi', payment['id'] ?? '-'],
        ['Kode Booking', payment['kode_booking']],
        ['Jumlah', _formatRupiah(payment['jumlah'])],
        ['Metode', _displayValue(payment['metode'])],
        [
          'Status verifikasi',
          _displayValue(payment['status_verifikasi'] ?? payment['status']),
        ],
        [
          'Tanggal transaksi',
          _formatDateValue(payment['dibayar_pada'] ?? payment['created_at']),
        ],
      ]),
    ));
    return document.save();
  }

  static Future<Uint8List> generateInvoicePdf(
    Map<String, dynamic> booking, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    const title = 'FAKTUR BOOKING LAPANGAN';
    final document = _document(title, documentMetadata);
    document.addPage(pw.Page(
      build: (_) => _receiptBody(title, documentMetadata, [
        ['Kode Booking', booking['kode_booking']],
        ['Member', _displayValue(booking['nama_member'])],
        ['Lapangan', _displayValue(booking['nama_lapangan'])],
        ['Tanggal Main', _formatDateValue(booking['tanggal_main'])],
        ['Jam', _bookingTimeRange(booking)],
        if (booking['durasi_jam'] != null)
          ['Durasi', '${booking['durasi_jam']} jam'],
        ['Status', _displayValue(booking['status'])],
        ['Total Tagihan', _formatRupiah(booking['total_harga'])],
      ]),
    ));
    return document.save();
  }

  static String _bookingTimeRange(Map<String, dynamic> booking) {
    final rawStart = booking['jam_mulai']?.toString() ?? '';
    final parts = rawStart.split(':');
    if (parts.length < 2) {
      return '${rawStart.isEmpty ? '-' : rawStart} - ${booking['jam_selesai'] ?? '-'}';
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    final second = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
    final duration = double.tryParse('${booking['durasi_jam']}');
    if (hour == null || minute == null || duration == null || duration <= 0) {
      return '$rawStart - ${booking['jam_selesai'] ?? '-'}';
    }
    final dayParts = (booking['tanggal_main']?.toString() ?? '').split('-');
    final date = dayParts.length == 3
        ? DateTime.tryParse('${dayParts[0]}-${dayParts[1]}-${dayParts[2]}')
        : null;
    final start = DateTime(
      date?.year ?? 2000,
      date?.month ?? 1,
      date?.day ?? 1,
      hour,
      minute,
      second,
    );
    final end = start.add(Duration(minutes: (duration * 60).round()));
    String clock(DateTime value) =>
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    final nextDay = end.year != start.year ||
        end.month != start.month ||
        end.day != start.day;
    return '${clock(start)} - ${clock(end)}${nextDay ? ' (hari berikutnya)' : ''}';
  }

  static Future<Uint8List> generateBookingReportPdf(
    List<Map<String, dynamic>> bookings,
    String period, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    final document = _document('LAPORAN BOOKING', documentMetadata);
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: _reportPageMargin,
      maxPages: _reportMaxPages,
      build: (_) => [
        _header('LAPORAN BOOKING', documentMetadata, period: period),
        _reportTable(
          headers: const [
            'Kode Booking',
            'Nama Member',
            'Lapangan',
            'Tanggal Main',
            'Jam',
            'Durasi',
            'Status',
            'Total',
          ],
          data: bookings
              .map((item) => [
                    _displayValue(item['kode_booking']),
                    _displayValue(item['nama_member']),
                    _displayValue(item['nama_lapangan']),
                    _formatDateValue(item['tanggal_main']),
                    _bookingTimeRange(item),
                    item['durasi_jam'] == null
                        ? '1 jam'
                        : '${item['durasi_jam']} jam',
                    _displayValue(item['status']),
                    _formatRupiah(item['total_harga']),
                  ])
              .toList(),
        ),
        _reportSignature(documentMetadata),
      ],
    ));
    return document.save();
  }

  static Future<void> previewCustomerReport(
    List<Map<String, dynamic>> customers,
    String period,
  ) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generateCustomerReportPdf(
        customers,
        period,
        metadata: metadata,
      ),
      name: 'laporan-pelanggan.pdf',
    );
  }

  static Future<void> previewPaymentReport(
    List<Map<String, dynamic>> payments,
    String period,
  ) async {
    final metadata = await _loadMetadata();
    await Printing.layoutPdf(
      onLayout: (_) => generatePaymentReportPdf(
        payments,
        period,
        metadata: metadata,
      ),
      name: 'laporan-pembayaran.pdf',
    );
  }

  static Future<Uint8List> generateCustomerReportPdf(
    List<Map<String, dynamic>> customers,
    String period, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    final document = _document('LAPORAN PELANGGAN', documentMetadata);
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: _reportPageMargin,
      maxPages: _reportMaxPages,
      build: (_) => [
        _header('LAPORAN PELANGGAN', documentMetadata, period: period),
        _reportTable(
          headers: const [
            'ID',
            'Nama Pelanggan',
            'Username',
            'No. Telepon',
            'Tanggal Daftar',
            'Total Booking',
          ],
          data: customers
              .map((item) => [
                    _displayValue(item['id']),
                    _displayValue(item['nama']),
                    _displayValue(item['username']),
                    _displayValue(item['no_telepon']),
                    _formatDateValue(item['created_at']),
                    item['total_booking'] ?? 0,
                  ])
              .toList(),
        ),
        _reportSignature(documentMetadata),
      ],
    ));
    return document.save();
  }

  static Future<Uint8List> generatePaymentReportPdf(
    List<Map<String, dynamic>> payments,
    String period, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    final document = _document('LAPORAN PEMBAYARAN', documentMetadata);
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: _reportPageMargin,
      maxPages: _reportMaxPages,
      build: (_) => [
        _header('LAPORAN PEMBAYARAN', documentMetadata, period: period),
        _reportTable(
          headers: const [
            'ID Transaksi',
            'Kode Booking',
            'Nama Member',
            'Tanggal',
            'Jumlah',
            'Metode',
            'Status Pembayaran',
          ],
          data: payments
              .map((item) => [
                    _displayValue(item['id']),
                    _displayValue(item['kode_booking']),
                    _displayValue(item['nama_member']),
                    _formatDateValue(
                        item['dibayar_pada'] ?? item['created_at']),
                    _formatRupiah(item['jumlah']),
                    _displayValue(item['metode']),
                    _displayValue(item['status_verifikasi']),
                  ])
              .toList(),
        ),
        _reportSignature(documentMetadata),
      ],
    ));
    return document.save();
  }

  static Future<Uint8List> generateRevenueReportPdf(
    Map<String, dynamic> report,
    String period, {
    PrintMetadata metadata = const PrintMetadata(),
  }) async {
    final documentMetadata = await _withLogo(metadata);
    final document = _document('LAPORAN PENDAPATAN', documentMetadata);
    final booking = Map<String, dynamic>.from(report['booking'] as Map? ?? {});
    final payment =
        Map<String, dynamic>.from(report['pembayaran'] as Map? ?? {});
    final fields = List<Map<String, dynamic>>.from(
      (report['lapangan_paling_digunakan'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: _reportPageMargin,
      maxPages: _reportMaxPages,
      build: (_) => [
        _header('LAPORAN PENDAPATAN', documentMetadata, period: period),
        _reportTable(
          headers: const ['Ringkasan', 'Jumlah'],
          data: [
            ['Total Booking', booking['total_booking'] ?? 0],
            ['Nilai Booking', _formatRupiah(booking['nilai_booking'])],
            ['Total Transaksi', payment['total_transaksi'] ?? 0],
            ['Pembayaran Masuk', _formatRupiah(payment['total_pembayaran'])],
            [
              'Dana Dikembalikan',
              _formatRupiah(payment['total_pengembalian']),
            ],
            [
              'Pendapatan Bersih',
              _formatRupiah(
                payment['pendapatan_bersih'] ??
                    ((num.tryParse('${payment['total_pembayaran']}') ?? 0) -
                        (num.tryParse('${payment['total_pengembalian']}') ??
                            0)),
              ),
            ],
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text('Rincian Penggunaan Lapangan',
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        _reportTable(
          headers: const ['Lapangan', 'Jumlah Booking', 'Jam Penggunaan'],
          data: fields
              .map((item) => [
                    _displayValue(item['nama']),
                    item['total_booking'] ?? 0,
                    '${item['total_jam'] ?? 0} jam',
                  ])
              .toList(),
        ),
        _reportSignature(documentMetadata),
      ],
    ));
    return document.save();
  }

  static pw.Document _document(String title, PrintMetadata metadata) {
    return pw.Document(author: metadata.businessName, title: title);
  }

  static pw.Widget _header(String title, PrintMetadata metadata,
      {String? period}) {
    final logoBytes = metadata.logoBytes;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoBytes != null)
              pw.Image(
                pw.MemoryImage(logoBytes),
                width: 56,
                height: 56,
                fit: pw.BoxFit.contain,
              ),
            if (logoBytes != null) pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    metadata.businessName.toUpperCase(),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    title,
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (metadata.address.isNotEmpty) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      metadata.address,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ],
              ),
            ),
            if (logoBytes != null) pw.SizedBox(width: 66),
          ],
        ),
        pw.SizedBox(height: 8),
        if (period != null) pw.Center(child: pw.Text('Periode: $period')),
        pw.Divider(color: PdfColors.grey600),
        pw.SizedBox(height: 12),
      ],
    );
  }

  static pw.Widget _receiptBody(
    String title,
    PrintMetadata metadata,
    List<List<dynamic>> rows,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _header(title, metadata),
        _reportTable(
          headers: const ['Keterangan', 'Detail'],
          data: rows.map((row) => [row[0], _displayValue(row[1])]).toList(),
          columnWidths: const {
            0: pw.FlexColumnWidth(1),
            1: pw.FlexColumnWidth(1.7),
          },
          fontSize: 9,
        ),
        pw.Spacer(),
        pw.SizedBox(height: 12),
        pw.Text('Terima kasih telah menggunakan layanan kami.'),
        pw.SizedBox(height: 18),
        _signatureBlock(metadata),
      ],
    );
  }

  static pw.Widget _signatureBlock(PrintMetadata metadata) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 220,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(formatSignatureDate(metadata.city, DateTime.now()),
                textAlign: pw.TextAlign.center),
            pw.SizedBox(height: 4),
            pw.Text(metadata.responsibleRole, textAlign: pw.TextAlign.center),
            pw.SizedBox(height: 24),
            pw.Text(metadata.responsibleName,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _reportSignature(PrintMetadata metadata) {
    return pw.Inseparable(
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.SizedBox(height: 28),
          _signatureBlock(metadata),
        ],
      ),
    );
  }

  static String _dateLabel(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatSignatureDate(String city, DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return '$city, ${weekdays[date.weekday - 1]}, ${_dateLabel(date)}';
  }

  static String _formatRupiah(Object? value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return 'Rp 0';

    var normalized = raw
        .replaceAll(RegExp(r'rp\s*', caseSensitive: false), '')
        .replaceAll(' ', '');
    if (RegExp(r'^-?\d{1,3}(\.\d{3})+(,\d+)?$').hasMatch(normalized)) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    }
    final amount = num.tryParse(normalized) ??
        num.tryParse(normalized.replaceAll(',', '.')) ??
        num.tryParse(normalized.replaceAll(RegExp(r'[^\d-]'), '')) ??
        0;
    final rounded = amount.round();
    final negative = rounded < 0;
    final digits = rounded.abs().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    return 'Rp ${negative ? '-' : ''}$grouped';
  }

  static String _formatDateValue(
    Object? value, {
    String fallback = 'Tanggal belum tersedia',
  }) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty || raw.toLowerCase() == 'null') return fallback;
    final parsed =
        DateTime.tryParse(raw) ?? DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (parsed == null) return raw;
    final includeTime = raw.contains(':');
    final time = '${parsed.hour.toString().padLeft(2, '0')}:'
        '${parsed.minute.toString().padLeft(2, '0')}';
    return '${_dateLabel(parsed)}${includeTime ? ' $time' : ''}';
  }

  static String _displayValue(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty || text.toLowerCase() == 'null' ? '-' : text;
  }

  static pw.Widget _reportTable({
    required List<String> headers,
    required List<List<dynamic>> data,
    Map<int, pw.TableColumnWidth>? columnWidths,
    double fontSize = 8,
  }) {
    final rows = data.isEmpty
        ? [
            <dynamic>[
              'Tidak ada data',
              ...List<String>.filled(headers.length - 1, '')
            ]
          ]
        : data;
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.6),
      defaultColumnWidth: const pw.FlexColumnWidth(),
      columnWidths: columnWidths,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      cellStyle: pw.TextStyle(fontSize: fontSize, color: _ink),
      headerStyle: pw.TextStyle(
        fontSize: fontSize,
        fontWeight: pw.FontWeight.bold,
        color: _ink,
      ),
      headerAlignment: pw.Alignment.center,
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }
}
