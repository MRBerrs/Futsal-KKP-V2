import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:futsal_app/screens/admin/settings_screen.dart';
import 'package:futsal_app/services/api_client.dart';

void main() {
  testWidgets('saving the 24-hour option sends null operational hours',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final api = _FakeSettingsApi();
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(api: api)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-save')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('settings-save')));
    await tester.pumpAndSettle();

    expect(find.text('Buka 24 Jam'), findsOneWidget);
    expect(api.savedBody?['jam_buka'], isNull);
    expect(api.savedBody?['jam_tutup'], isNull);
  });
}

class _FakeSettingsApi extends ApiClient {
  Map<String, dynamic>? savedBody;

  @override
  Future<Map<String, dynamic>> request(
    String endpoint, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    if (method == 'PUT') {
      savedBody = body;
      return {'success': true, 'data': null};
    }
    return {
      'success': true,
      'data': {
        'nama_usaha': 'jR Futsal',
        'alamat': '',
        'jam_buka': '08:00:00',
        'jam_tutup': '23:00:00',
        'minimal_dp': 50,
        'aturan_pembatalan': '',
        'info_pembayaran': '',
      },
    };
  }
}
