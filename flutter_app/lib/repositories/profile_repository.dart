import '../models/user.dart';
import '../services/api_client.dart';

class ProfileRepository {
  ProfileRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<User> getProfile() async {
    final response = await _client.request('profile.php');
    return User.fromJson(Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    String email = '',
  }) async {
    await _client.request('profile.php', method: 'PUT', body: {
      'nama': name,
      'no_telepon': phone,
      'email': email,
    });
  }
}
