import '../models/field.dart';
import '../services/api_client.dart';

class FieldRepository {
  FieldRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Field>> getFields() async {
    final response = await _client.request('lapangan.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Field.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<Field>> getActiveFields() async {
    final response = await _client.request('katalog_lapangan.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Field.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> createField({
    required String name,
    required double price,
    String? description,
    String? facilities,
  }) async {
    await _client.request('lapangan.php', method: 'POST', body: {
      'nama': name,
      'harga_per_jam': price,
      'deskripsi': description,
      'fasilitas': facilities,
    });
  }

  Future<void> updateField({
    required int id,
    required String name,
    required double price,
    required String status,
    String? description,
    String? facilities,
  }) async {
    await _client.request('lapangan.php', method: 'PUT', body: {
      'id': id,
      'nama': name,
      'harga_per_jam': price,
      'status': status,
      'deskripsi': description,
      'fasilitas': facilities,
    });
  }
}
