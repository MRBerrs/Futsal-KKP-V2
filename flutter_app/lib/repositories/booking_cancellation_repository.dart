import '../models/booking_cancellation.dart';
import '../services/api_client.dart';

class BookingCancellationRepository {
  BookingCancellationRepository({ApiClient? client})
      : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<BookingCancellation>> getRequests() async {
    final response = await _client.request('booking_cancellations.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => BookingCancellation.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  Future<void> decide({
    required int requestId,
    required String action,
    String? note,
    String? reference,
  }) async {
    await _client.request('booking_cancellations.php', method: 'PUT', body: {
      'permintaan_id': requestId,
      'aksi': action,
      'catatan_admin': note,
      'nomor_referensi': reference,
    });
  }
}
