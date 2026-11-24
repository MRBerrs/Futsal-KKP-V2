import '../models/member.dart';
import '../services/api_client.dart';

class MemberRepository {
  MemberRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Member>> getMembers() async {
    final response = await _client.request('members.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Member.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> createMember({
    required String name,
    required String phone,
    String email = '',
    String address = '',
  }) async {
    await _client.request('members.php', method: 'POST', body: {
      'nama': name,
      'no_telepon': phone,
      'email': email,
      'alamat': address,
    });
  }

  Future<void> updateMember({
    required int id,
    required String name,
    required String phone,
    required bool active,
    String email = '',
    String address = '',
  }) async {
    await _client.request('members.php', method: 'PUT', body: {
      'id': id,
      'nama': name,
      'no_telepon': phone,
      'email': email,
      'alamat': address,
      'aktif': active ? 1 : 0,
    });
  }
}
