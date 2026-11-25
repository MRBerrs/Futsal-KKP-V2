// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:futsal_app/main.dart';

void main() {
  testWidgets('menampilkan halaman login saat belum memiliki session',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FutsalApp(hasSession: false));
    await tester.pumpAndSettle();

    expect(find.text('jR Futsal'), findsOneWidget);
    expect(find.text('Username atau email'), findsOneWidget);
    expect(find.text('Masuk dengan username atau email.'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('menjelaskan email dan username sebagai opsi login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FutsalApp(hasSession: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum punya akun? Buat akun customer'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib; bisa dipakai untuk login.'), findsOneWidget);
    expect(
        find.text('Login bisa memakai username atau email.'), findsOneWidget);
  });
}
