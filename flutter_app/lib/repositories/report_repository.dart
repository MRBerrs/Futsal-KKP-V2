import '../models/report.dart';
import '../services/api_client.dart';

class ReportRepository {
  ReportRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<ReportSummary> getSummary({required String from, required String to}) async {
    final response = await _client.request('laporan.php', query: {
      'dari': from,
      'sampai': to,
    });
    return ReportSummary.fromJson(Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<List<Map<String, dynamic>>> getDetail({required String type, required String from, required String to}) async {
    final response = await _client.request('laporan_detail.php', query: {
      'jenis': type,
      'dari': from,
      'sampai': to,
    });
    final data = response['data'] as List? ?? [];
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }
}
