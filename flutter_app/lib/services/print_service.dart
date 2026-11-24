import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PrintService {
  static const _ink = PdfColors.black;

  static Future<void> previewPayment(Map<String, dynamic> payment) async {
    await Printing.layoutPdf(
      onLayout: (_) => _paymentPdf(payment),
      name: 'nota-pembayaran-${payment['kode_booking'] ?? 'booking'}.pdf',
    );
  }

  static Future<void> previewInvoice(Map<String, dynamic> booking) async {
    await Printing.layoutPdf(
      onLayout: (_) => _invoicePdf(booking),
      name: 'faktur-${booking['kode_booking'] ?? 'booking'}.pdf',
    );
  }

  static Future<void> previewBookingReport(
    List<Map<String, dynamic>> bookings,
    String period,
  ) async {
    await Printing.layoutPdf(
      onLayout: (_) => _bookingReportPdf(bookings, period),
      name: 'laporan-booking.pdf',
    );
  }

  static Future<void> previewRevenueReport(
    Map<String, dynamic> report,
    String period,
  ) async {
    await Printing.layoutPdf(
      onLayout: (_) => _revenueReportPdf(report, period),
      name: 'laporan-pendapatan.pdf',
    );
  }

  static Future<Uint8List> _paymentPdf(Map<String, dynamic> payment) async {
    final document = _document('NOTA PEMBAYARAN');
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      build: (_) => _receiptBody('NOTA PEMBAYARAN', [
        ['Kode Booking', payment['kode_booking']],
        ['Jumlah', 'Rp ${payment['jumlah'] ?? 0}'],
        ['Metode', payment['metode']],
        ['Status', payment['status']],
        ['Tanggal', payment['dibayar_pada'] ?? payment['created_at']],
      ]),
    ));
    return document.save();
  }

  static Future<Uint8List> _invoicePdf(Map<String, dynamic> booking) async {
    final document = _document('FAKTUR BOOKING');
    document.addPage(pw.Page(
      build: (_) => _receiptBody('FAKTUR BOOKING', [
        ['Kode Booking', booking['kode_booking']],
        ['Member', booking['nama_member']],
        ['Lapangan', booking['nama_lapangan']],
        ['Tanggal Main', booking['tanggal_main']],
        ['Jam', '${booking['jam_mulai'] ?? '-'} - ${booking['jam_selesai'] ?? '-'}'],
        ['Status', booking['status']],
        ['Total', 'Rp ${booking['total_harga'] ?? 0}'],
      ]),
    ));
    return document.save();
  }

  static Future<Uint8List> _bookingReportPdf(
    List<Map<String, dynamic>> bookings,
    String period,
  ) async {
    final document = _document('LAPORAN BOOKING');
    document.addPage(pw.MultiPage(
      build: (_) => [
        _header('LAPORAN BOOKING', period),
        pw.TableHelper.fromTextArray(
          headers: const ['Kode', 'Member', 'Lapangan', 'Tanggal', 'Status'],
          data: bookings.map((item) => [
            item['kode_booking'] ?? '-',
            item['nama_member'] ?? '-',
            item['nama_lapangan'] ?? '-',
            item['tanggal_main'] ?? '-',
            item['status'] ?? '-',
          ]).toList(),
          headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.white),
          cellPadding: const pw.EdgeInsets.all(6),
        ),
      ],
    ));
    return document.save();
  }

  static Future<void> previewCustomerReport(
    List<Map<String, dynamic>> customers,
    String period,
  ) async {
    await Printing.layoutPdf(
      onLayout: (_) => _customerReportPdf(customers, period),
      name: 'laporan-pelanggan.pdf',
    );
  }

  static Future<void> previewPaymentReport(
    List<Map<String, dynamic>> payments,
    String period,
  ) async {
    await Printing.layoutPdf(
      onLayout: (_) => _paymentReportPdf(payments, period),
      name: 'laporan-pembayaran.pdf',
    );
  }

  static Future<Uint8List> _customerReportPdf(
    List<Map<String, dynamic>> customers,
    String period,
  ) async {
    final document = _document('LAPORAN PELANGGAN');
    document.addPage(pw.MultiPage(build: (_) => [
      _header('LAPORAN PELANGGAN', period),
      pw.TableHelper.fromTextArray(
        headers: const ['Nama', 'Username', 'Telepon', 'Total Booking'],
        data: customers.map((item) => [
          item['nama'] ?? '-', item['username'] ?? '-',
          item['no_telepon'] ?? '-', item['total_booking'] ?? 0,
        ]).toList(),
        headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.white),
      ),
    ]));
    return document.save();
  }

  static Future<Uint8List> _paymentReportPdf(
    List<Map<String, dynamic>> payments,
    String period,
  ) async {
    final document = _document('LAPORAN PEMBAYARAN');
    document.addPage(pw.MultiPage(build: (_) => [
      _header('LAPORAN PEMBAYARAN', period),
      pw.TableHelper.fromTextArray(
        headers: const ['Booking', 'Member', 'Jumlah', 'Metode', 'Status'],
        data: payments.map((item) => [
          item['kode_booking'] ?? '-', item['nama_member'] ?? '-',
          'Rp ${item['jumlah'] ?? 0}', item['metode'] ?? '-',
          item['status_verifikasi'] ?? '-',
        ]).toList(),
        headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.white),
      ),
    ]));
    return document.save();
  }

  static Future<Uint8List> _revenueReportPdf(
    Map<String, dynamic> report,
    String period,
  ) async {
    final document = _document('LAPORAN PENDAPATAN');
    final booking = Map<String, dynamic>.from(report['booking'] as Map? ?? {});
    final payment = Map<String, dynamic>.from(report['pembayaran'] as Map? ?? {});
    final fields = List<Map<String, dynamic>>.from(
      (report['lapangan_paling_digunakan'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );
    document.addPage(pw.MultiPage(
      build: (_) => [
        _header('LAPORAN PENDAPATAN', period),
        _summaryTable([
          ['Total Booking', booking['total_booking'] ?? 0],
          ['Nilai Booking', 'Rp ${booking['nilai_booking'] ?? 0}'],
          ['Total Transaksi', payment['total_transaksi'] ?? 0],
          ['Total Pembayaran', 'Rp ${payment['total_pembayaran'] ?? 0}'],
        ]),
        pw.SizedBox(height: 18),
        pw.Text('Lapangan Paling Digunakan', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: const ['Lapangan', 'Booking', 'Jam'],
          data: fields.map((item) => [
            item['nama'] ?? '-',
            item['total_booking'] ?? 0,
            item['total_jam'] ?? 0,
          ]).toList(),
          headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.white),
        ),
      ],
    ));
    return document.save();
  }

  static pw.Document _document(String title) {
    return pw.Document(author: 'jR Futsal', title: title);
  }

  static pw.Widget _header(String title, String period) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('JAYA RAYA FUTSAL ACADEMY', style: const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _ink)),
      pw.SizedBox(height: 4),
      pw.Text(title, style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.Text('Periode: $period'),
      pw.Divider(color: PdfColors.grey600),
      pw.SizedBox(height: 12),
    ]);
  }

  static pw.Widget _receiptBody(String title, List<List<dynamic>> rows) {
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      _header(title, DateTime.now().toString().substring(0, 10)),
      pw.Table(
        columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1.5)},
        children: rows.map((row) => pw.TableRow(children: [
          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(row[0].toString())),
          pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(row[1]?.toString() ?? '-')),
        ])).toList(),
      ),
      pw.Spacer(),
      pw.Text('Terima kasih telah menggunakan layanan kami.'),
    ]);
  }

  static pw.Widget _summaryTable(List<List<dynamic>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400),
      children: rows.map((row) => pw.TableRow(children: [
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(row[0].toString())),
        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(row[1].toString())),
      ])).toList(),
    );
  }
}
