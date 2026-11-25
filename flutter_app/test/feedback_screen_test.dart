import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/models/feedback_item.dart';
import 'package:futsal_app/repositories/feedback_repository.dart';
import 'package:futsal_app/screens/feedback/feedback_screen.dart';

void main() {
  group('FeedbackScreen', () {
    testWidgets('validates required fields before sending feedback',
        (tester) async {
      final repository = _FakeFeedbackRepository();
      await _pumpFeedbackScreen(tester, repository);

      await tester.tap(find.widgetWithText(FilledButton, 'Kirim masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Kategori wajib dipilih'), findsOneWidget);
      expect(find.text('Judul wajib diisi'), findsOneWidget);
      expect(find.text('Ceritakan keluhan atau saran secara lengkap'),
          findsOneWidget);
      expect(repository.submissions, isEmpty);
    });

    testWidgets('submits a valid suggestion and confirms success',
        (tester) async {
      final repository = _FakeFeedbackRepository();
      await _pumpFeedbackScreen(tester, repository);

      await tester.tap(find.byKey(const ValueKey('feedback-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saran').last);
      await tester.enterText(
        find.byKey(const ValueKey('feedback-subject')),
        'Tambah filter jadwal',
      );
      await tester.enterText(
        find.byKey(const ValueKey('feedback-message')),
        'Mohon tambahkan filter tanggal supaya saya lebih mudah mencari jadwal.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Kirim masukan'));
      await tester.pumpAndSettle();

      expect(repository.submissions, hasLength(1));
      expect(repository.submissions.single['kategori'], 'saran');
      expect(repository.submissions.single['judul'], 'Tambah filter jadwal');
      expect(
          find.text('Masukan berhasil dikirim. Terima kasih!'), findsOneWidget);
    });

    testWidgets('admin can read user feedback and submit a response',
        (tester) async {
      final repository = _FakeFeedbackRepository(
        initialItems: const [
          FeedbackItem(
            id: 12,
            senderName: 'Andi Pratama',
            category: 'Bug',
            subject: 'Jadwal tidak muncul',
            message: 'Jadwal hari Minggu kosong padahal lapangan tersedia.',
            status: 'baru',
            createdAt: '2026-11-25 10:00:00',
          ),
        ],
      );
      await _pumpFeedbackScreen(tester, repository, role: 'admin');

      await tester.tap(find.text('Masukan pengguna'));
      await tester.pumpAndSettle();
      expect(find.text('Andi Pratama'), findsOneWidget);
      expect(find.text('Jadwal tidak muncul'), findsOneWidget);

      await tester.tap(find.text('Jadwal tidak muncul'));
      await tester.pumpAndSettle();
      expect(find.text('Tanggapi masukan'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('feedback-admin-response')),
        'Sudah kami cek dan perbaiki. Terima kasih.',
      );
      await tester.tap(find.text('Simpan tanggapan'));
      await tester.pumpAndSettle();

      expect(repository.responses, hasLength(1));
      expect(repository.responses.single['id'], 12);
      expect(repository.responses.single['tanggapan_admin'],
          'Sudah kami cek dan perbaiki. Terima kasih.');
      expect(repository.responses.single['status'], 'selesai');
    });

    testWidgets('form stays usable without layout overflow on a narrow phone',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpFeedbackScreen(tester, _FakeFeedbackRepository());
      await tester.ensureVisible(
        find.byKey(const ValueKey('feedback-message')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('feedback-message')), findsOneWidget);
    });
  });
}

Future<void> _pumpFeedbackScreen(
  WidgetTester tester,
  FeedbackRepository repository, {
  String role = 'customer',
}) async {
  await tester.pumpWidget(MaterialApp(
    home: FeedbackScreen(role: role, repository: repository),
  ));
  await tester.pumpAndSettle();
}

class _FakeFeedbackRepository extends FeedbackRepository {
  _FakeFeedbackRepository({this.initialItems = const []});

  final List<FeedbackItem> initialItems;
  final submissions = <Map<String, dynamic>>[];
  final responses = <Map<String, dynamic>>[];

  @override
  Future<List<FeedbackItem>> getFeedback({bool mine = false}) async =>
      initialItems;

  @override
  Future<void> submit({
    required String category,
    required String subject,
    required String message,
  }) async {
    submissions.add({
      'kategori': category,
      'judul': subject,
      'pesan': message,
    });
  }

  @override
  Future<void> respond({
    required int id,
    required String status,
    required String response,
  }) async {
    responses.add({
      'id': id,
      'status': status,
      'tanggapan_admin': response,
    });
  }
}
