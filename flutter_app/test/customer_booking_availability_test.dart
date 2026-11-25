import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/field.dart';
import 'package:futsal_app/models/schedule.dart';
import 'package:futsal_app/repositories/booking_repository.dart';
import 'package:futsal_app/repositories/schedule_repository.dart';
import 'package:futsal_app/screens/customer/customer_booking_screen.dart';

void main() {
  testWidgets('explains when no schedule slots are configured', (tester) async {
    final schedules = _FakeScheduleRepository(const [[]]);
    await _pumpBookingScreen(tester, schedules);

    expect(
        find.text('Belum ada slot jadwal untuk tanggal ini.'), findsOneWidget);
    expect(find.text('Muat ulang jadwal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explains when all slots are occupied', (tester) async {
    final schedules = _FakeScheduleRepository(const [
      [
        Schedule(
          id: 1,
          startTime: '09:00:00',
          endTime: '10:00:00',
          isAvailable: false,
        ),
      ],
    ]);
    await _pumpBookingScreen(tester, schedules);

    expect(
        find.text('Tidak ada slot tersedia pada tanggal ini.'), findsOneWidget);
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refreshes slots and clears selection after a booking conflict',
      (tester) async {
    final schedules = _FakeScheduleRepository([
      const [
        Schedule(id: 1, startTime: '23:00:00', endTime: '23:59:59'),
      ],
      const [
        Schedule(
          id: 1,
          startTime: '23:00:00',
          endTime: '23:59:59',
          isAvailable: false,
        ),
      ],
    ]);
    final bookings = _FakeBookingRepository();
    await _pumpBookingScreen(tester, schedules, bookings: bookings);

    final slot = find.byKey(const ValueKey('booking-slot-1'));
    await tester.ensureVisible(slot);
    await tester.pumpAndSettle();
    await tester.tap(slot);
    await tester.pump();
    final confirmButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Konfirmasi Booking'),
    );
    expect(confirmButton.onPressed, isNotNull);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Konfirmasi Booking'),
    );
    await tester.tap(find.text('Konfirmasi Booking'));
    await tester.pumpAndSettle();

    expect(bookings.calls, 1);
    expect(schedules.calls, 2);
    expect(find.text('Slot sudah tidak tersedia. Pilih slot lain.'),
        findsOneWidget);
    expect(
        find.text('Tidak ada slot tersedia pada tanggal ini.'), findsOneWidget);
    final confirmButtonAfterRefresh = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Konfirmasi Booking'),
    );
    expect(confirmButtonAfterRefresh.onPressed, isNull);
  });
}

Future<void> _pumpBookingScreen(
  WidgetTester tester,
  ScheduleRepository schedules, {
  BookingRepository? bookings,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: CustomerBookingScreen(
      field: const Field(id: 1, name: 'Lapangan 1', pricePerHour: 170000),
      scheduleRepository: schedules,
      bookingRepository: bookings ?? _FakeBookingRepository(),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    ),
  ));
  await tester.pumpAndSettle();
}

class _FakeScheduleRepository extends ScheduleRepository {
  _FakeScheduleRepository(this.responses);

  final List<List<Schedule>> responses;
  int calls = 0;

  @override
  Future<List<Schedule>> getSchedules({int? fieldId, String? date}) async {
    final index = calls++;
    return responses[index.clamp(0, responses.length - 1)];
  }
}

class _FakeBookingRepository extends BookingRepository {
  int calls = 0;

  @override
  Future<Map<String, dynamic>> createCustomerBooking({
    required int fieldId,
    required int scheduleId,
    required String date,
    required double duration,
  }) async {
    calls++;
    throw Exception('Rentang waktu lapangan tersebut sudah dipesan');
  }
}
