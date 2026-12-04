import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/booking.dart';
import 'package:futsal_app/repositories/booking_repository.dart';
import 'package:futsal_app/screens/customer/my_bookings_screen.dart';

void main() {
  testWidgets('shows pending cancellation review and hides duplicate action',
      (tester) async {
    final repository = _FakeBookingRepository([
      _booking(
        status: 'konfirmasi',
        cancellationStatus: 'pending',
        cancellationReason: 'Jadwal berubah',
      ),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: MyBookingsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Menunggu persetujuan Admin'), findsOneWidget);
    expect(find.textContaining('Jadwal berubah'), findsOneWidget);
    expect(find.text('Ajukan pembatalan'), findsNothing);
    expect(find.text('Batalkan'), findsNothing);
  });

  testWidgets('shows the exact refund amount while admin processes it',
      (tester) async {
    final repository = _FakeBookingRepository([
      _booking(
        status: 'batal',
        cancellationStatus: 'disetujui',
        refundStatus: 'menunggu',
        refundAmount: 85000,
      ),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: MyBookingsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Pembatalan disetujui'), findsOneWidget);
    expect(find.text('Refund menunggu: Rp 85.000'), findsOneWidget);
  });
}

Booking _booking({
  required String status,
  String? cancellationStatus,
  String? cancellationReason,
  String? refundStatus,
  double refundAmount = 0,
}) =>
    Booking(
      id: 17,
      code: 'BKG-TEST-017',
      date: '2099-12-31',
      status: status,
      fieldName: 'Lapangan 1',
      totalPrice: 170000,
      totalPaid: 85000,
      cancellationStatus: cancellationStatus,
      cancellationReason: cancellationReason,
      refundStatus: refundStatus,
      refundAmount: refundAmount,
    );

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository(this.bookings);

  final List<Booking> bookings;

  @override
  Future<List<Booking>> getMyBookings() async => bookings;
}
