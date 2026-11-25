import '../models/feedback_item.dart';
import '../services/api_client.dart';

class FeedbackRepository {
  FeedbackRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<FeedbackItem>> getFeedback({bool mine = false}) async {
    final response = await _client.request(
      'feedback.php',
      query: mine ? const {'mine': '1'} : null,
    );
    final data = response['data'] as List? ?? [];
    return data
        .map((item) =>
            FeedbackItem.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> submit({
    required String category,
    required String subject,
    required String message,
  }) async {
    await _client.request('feedback.php', method: 'POST', body: {
      'kategori': category,
      'judul': subject,
      'pesan': message,
    });
  }

  Future<void> respond({
    required int id,
    required String status,
    required String response,
  }) async {
    await _client.request('feedback.php', method: 'PUT', body: {
      'id': id,
      'status': status,
      'tanggapan_admin': response,
    });
  }
}
