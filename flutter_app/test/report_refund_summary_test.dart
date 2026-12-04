import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/report.dart';

void main() {
  test('keeps refunded money separate from gross payments and net revenue', () {
    final report = ReportSummary.fromJson({
      "booking": {"total_booking": 2, "nilai_booking": 340000},
      "pembayaran": {
        "total_transaksi": 2,
        "total_pembayaran": 170000,
        "total_pengembalian": 85000,
        "pendapatan_bersih": 85000,
      },
      'lapangan_paling_digunakan': const [],
    });

    expect(report.paymentValue, 170000);
    expect(report.refundValue, 85000);
    expect(report.netRevenue, 85000);
  });
}
