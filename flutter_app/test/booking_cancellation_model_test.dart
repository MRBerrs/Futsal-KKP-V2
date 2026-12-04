import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/booking.dart';

void main() {
  test('reads cancellation decision and refund status from API', () {
    final booking = Booking.fromJson({
      'id': 17,
      'kode_booking': 'BKG-TEST-017',
      'tanggal_main': '2026-12-20',
      'status': 'batal',
      'status_pembatalan': 'disetujui',
      'alasan_pembatalan': 'Jadwal berubah',
      'catatan_admin_pembatalan': 'Permintaan disetujui',
      'status_refund': 'menunggu',
      'jumlah_refund': '85000.00',
    });

    expect(booking.cancellationStatus, 'disetujui');
    expect(booking.cancellationReason, 'Jadwal berubah');
    expect(booking.cancellationNote, 'Permintaan disetujui');
    expect(booking.refundStatus, 'menunggu');
    expect(booking.refundAmount, 85000);
  });
}
