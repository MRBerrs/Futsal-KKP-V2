import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/services/print_service.dart';

void main() {
  test('formats Indonesian report signature with city and weekday', () {
    expect(
      PrintService.formatSignatureDate('Jakarta', DateTime(2026, 12, 2)),
      'Jakarta, Rabu, 2 Desember 2026',
    );
  });

  test('generates valid PDF bytes for receipts, invoices and reports',
      () async {
    final documents = <List<int>>[
      await PrintService.generatePaymentPdf({
        'kode_booking': 'BKG-TEST-001',
        'jumlah': 170000,
        'metode': 'transfer',
        'status': 'lunas',
      }),
      await PrintService.generateInvoicePdf({
        'kode_booking': 'BKG-TEST-001',
        'nama_member': 'Andi',
        'nama_lapangan': 'Lapangan 1',
        'tanggal_main': '2026-12-01',
        'total_harga': 170000,
      }),
      await PrintService.generateBookingReportPdf(const [], '2026-12-01'),
      await PrintService.generateRevenueReportPdf({
        'booking': const {},
        'pembayaran': const {},
        'lapangan_paling_digunakan': const [],
      }, '2026-12-01'),
      await PrintService.generateCustomerReportPdf(const [], '2026-12-01'),
      await PrintService.generatePaymentReportPdf(const [], '2026-12-01'),
    ];

    expect(documents, hasLength(6));
    for (final document in documents) {
      expect(ascii.decode(document.take(5).toList()), '%PDF-');
    }
  });
}
