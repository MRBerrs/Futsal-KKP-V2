import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/app_notification.dart';
import 'package:futsal_app/repositories/notification_repository.dart';
import 'package:futsal_app/screens/notifikasi/notification_screen.dart';

void main() {
  testWidgets('shows a retry action after a notification handshake failure',
      (tester) async {
    final repository = _FailOnceNotificationRepository();

    await tester.pumpWidget(MaterialApp(
      home: NotificationScreen(repository: repository),
    ));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Koneksi ke server terputus. Periksa internet atau hubungi Admin.',
      ),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(repository.loadCount, 2);
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
  });
}

class _FailOnceNotificationRepository extends NotificationRepository {
  int loadCount = 0;

  @override
  Future<List<AppNotification>> getNotifications() async {
    loadCount++;
    if (loadCount == 1) {
      throw Exception(
        'Server sedang tidak dapat dihubungi. Periksa koneksi internet atau hubungi Admin jR Futsal.',
      );
    }
    return const [];
  }
}
