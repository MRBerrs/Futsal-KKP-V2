import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/booking_cancellation.dart';
import 'package:futsal_app/repositories/booking_cancellation_repository.dart';
import 'package:futsal_app/screens/booking/booking_cancellations_screen.dart';

void main() {
  testWidgets('admin approval keeps verified money in refund queue',
      (tester) async {
    final repository = _FakeCancellationRepository([
      _request(totalPaid: 85000),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: BookingCancellationsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(find.text('BKG-TEST-017'), findsOneWidget);
    expect(find.text('Refund setelah disetujui: Rp 85.000'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setujui pembatalan'));
    await tester.pumpAndSettle();

    expect(repository.lastAction, 'setujui');
    expect(repository.lastRequestId, 41);
  });

  testWidgets('admin cannot approve until pending proof is verified',
      (tester) async {
    final repository = _FakeCancellationRepository([
      _request(pendingPaymentCount: 1),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: BookingCancellationsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi pembayaran yang masih pending dahulu.'),
        findsOneWidget);
    final approve = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Setujui'),
    );
    expect(approve.onPressed, isNull);
  });

  testWidgets('admin records a transfer reference before marking refund done',
      (tester) async {
    final repository = _FakeCancellationRepository([
      _request(
        status: 'disetujui',
        refundAmount: 85000,
        refundStatus: 'menunggu',
      ),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: BookingCancellationsScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tandai refund selesai'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('refund-reference')), 'TRF-7412');
    await tester.tap(find.text('Simpan status refund'));
    await tester.pumpAndSettle();

    expect(repository.lastAction, 'refund_selesai');
    expect(repository.lastReference, 'TRF-7412');
  });
}

BookingCancellation _request({
  String status = 'pending',
  int pendingPaymentCount = 0,
  double totalPaid = 85000,
  double refundAmount = 0,
  String? refundStatus,
}) =>
    BookingCancellation(
      id: 41,
      bookingId: 17,
      bookingCode: 'BKG-TEST-017',
      memberName: 'Andi Pratama',
      fieldName: 'Lapangan 1',
      date: '2099-12-31',
      startTime: '10:00',
      endTime: '11:00',
      reason: 'Jadwal berubah',
      status: status,
      adminNote: null,
      pendingPaymentCount: pendingPaymentCount,
      totalPaid: totalPaid,
      bankName: 'BCA',
      accountName: 'Andi Pratama',
      accountNumber: '1234567890',
      refundAmount: refundAmount,
      refundStatus: refundStatus,
      refundReference: null,
    );

class _FakeCancellationRepository extends BookingCancellationRepository {
  _FakeCancellationRepository(this.requests);

  final List<BookingCancellation> requests;
  String? lastAction;
  String? lastReference;
  int? lastRequestId;

  @override
  Future<List<BookingCancellation>> getRequests() async => requests;

  @override
  Future<void> decide({
    required int requestId,
    required String action,
    String? note,
    String? reference,
  }) async {
    lastRequestId = requestId;
    lastAction = action;
    lastReference = reference;
  }
}
