import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import 'api_client.dart';

class SessionService {
  Future<void> save(User user, String token) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('token', token);
    await preferences.setString('nama', user.name);
    await preferences.setString('role', user.role);
    await preferences.setString('username', user.username);
    await preferences.setInt('user_id', user.id);
    ApiClient.resetUnauthorizedState();
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
  }

  Future<User?> currentUser() async {
    final preferences = await SharedPreferences.getInstance();
    final username = preferences.getString('username');
    final name = preferences.getString('nama');
    final role = preferences.getString('role');
    final id = preferences.getInt('user_id');
    if (username == null || name == null || role == null || id == null) {
      return null;
    }
    return User(id: id, username: username, name: name, role: role);
  }
}
