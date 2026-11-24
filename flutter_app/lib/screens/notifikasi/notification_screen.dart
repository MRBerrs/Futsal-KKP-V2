import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../repositories/notification_repository.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final _repository = NotificationRepository();
  late Future<List<AppNotification>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadNotifications();
  }

  Future<List<AppNotification>> _loadNotifications() =>
      _repository.getNotifications();

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead) return;
    await _repository.markAsRead(item.id);
    setState(() {
      _future = _loadNotifications();
    });
  }

  Future<void> _markAllRead() async {
    await _repository.markAllAsRead();
    if (mounted) {
      setState(() {
        _future = _loadNotifications();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            onPressed: _markAllRead,
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: FutureBuilder<List<AppNotification>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat notifikasi: ${snapshot.error}'));
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('Belum ada notifikasi'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              final unread = !item.isRead;
              return ListTile(
                onTap: () => _markRead(item),
                tileColor: unread
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : null,
                leading: Icon(unread
                    ? Icons.notifications_active
                    : Icons.notifications_none),
                title: Text(item.title,
                    style: TextStyle(
                        fontWeight:
                            unread ? FontWeight.bold : FontWeight.normal)),
                subtitle: Text('${item.message}\n${item.createdAt ?? ''}'),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}
