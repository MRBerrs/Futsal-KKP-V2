import '../models/today_schedule.dart';
import '../services/api_client.dart';

class TodayScheduleRepository {
  TodayScheduleRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<TodaySchedule>> getTodaySchedules() async {
    final response = await _client.request('jadwal_hari_ini.php');
    final data = Map<String, dynamic>.from(response['data'] as Map);
    final schedules = data['jadwal'] as List? ?? [];
    return schedules
        .map((item) => TodaySchedule.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
