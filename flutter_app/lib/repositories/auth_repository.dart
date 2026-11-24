import '../models/user.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';

class AuthRepository {
  AuthRepository({ApiClient? client, SessionService? session})
      : _client = client ?? ApiClient(),
        _session = session ?? SessionService();

  final ApiClient _client;
  final SessionService _session;

  Future<User> login(
      {required String identifier, required String password}) async {
    final response = await _client.request('login.php', method: 'POST', body: {
      'username': identifier,
      'password': password,
    });
    final data = Map<String, dynamic>.from(response['data'] as Map);
    final token = data['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan');
    }
    final user = User.fromJson(data);
    await _session.save(user, token);
    return user;
  }

  Future<void> register(
      {required String username,
      required String email,
      required String password,
      required String name,
      required String phone}) async {
    await _client.request('register.php', method: 'POST', body: {
      'username': username,
      'email': email,
      'password': password,
      'nama': name,
      'no_telepon': phone,
    });
  }

  Future<void> logout() async {
    try {
      await _client.request('logout.php', method: 'POST');
    } finally {
      await _session.clear();
    }
  }
}
