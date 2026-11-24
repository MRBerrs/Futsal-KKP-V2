import '../models/schedule.dart';
import '../services/api_client.dart';

class ScheduleRepository {
  ScheduleRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Schedule>> getSchedules({int? fieldId, String? date}) async {
    final response = await _client.request(
      'jadwal.php',
      query: fieldId != null && date != null
          ? {
              'lapangan_id': fieldId.toString(),
              'tanggal': date,
            }
          : null,
    );
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Schedule.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
