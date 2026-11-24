import '../models/app_notification.dart';
import '../services/api_client.dart';

class NotificationRepository {
  NotificationRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<AppNotification>> getNotifications() async {
    final response = await _client.request('notifications.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> markAsRead(int notificationId) async {
    await _client.request('notifications.php', method: 'PUT', body: {
      'id': notificationId,
    });
  }

  Future<void> markAllAsRead() async {
    await _client.request('notifications.php', method: 'PUT', body: {
      'semua': true,
    });
  }
}
