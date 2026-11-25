import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/booking.dart';
import 'package:futsal_app/repositories/booking_repository.dart';
import 'package:futsal_app/screens/customer/my_bookings_screen.dart';

void main() {
  testWidgets('shows rejection state, admin note and retry payment action',
      (tester) async {
    final repository = _FakeBookingRepository([
      _booking(verification: 'ditolak', note: 'Bukti transfer tidak terbaca.'),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: MyBookingsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(find.text('DITOLAK'), findsOneWidget);
    expect(find.text('Alasan Admin: Bukti transfer tidak terbaca.'),
        findsOneWidget);
    expect(find.text('Bayar ulang'), findsOneWidget);
  });

  testWidgets('refreshes an open booking screen after admin rejects payment',
      (tester) async {
    final repository = _FakeBookingRepository([
      _booking(verification: 'pending'),
    ]);
    await tester.pumpWidget(MaterialApp(
      home: MyBookingsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu verifikasi'), findsOneWidget);

    repository.bookings = [_booking(verification: 'ditolak')];
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(repository.calls, greaterThanOrEqualTo(2));
    expect(find.text('DITOLAK'), findsOneWidget);
    expect(find.text('Menunggu verifikasi'), findsNothing);
  });
}

Booking _booking({required String verification, String? note}) => Booking(
      id: 1,
      code: 'BKG-TEST-001',
      date: '2099-12-31',
      status: 'pending',
      fieldName: 'Lapangan 1',
      startTime: '10:00',
      endTime: '11:00',
      totalPrice: 170000,
      paymentStatus: 'belum_bayar',
      paymentVerification: verification,
      paymentNote: note,
    );

class _FakeBookingRepository extends BookingRepository {
  _FakeBookingRepository(this.bookings);

  List<Booking> bookings;
  int calls = 0;

  @override
  Future<List<Booking>> getMyBookings() async {
    calls++;
    return bookings;
  }
}
