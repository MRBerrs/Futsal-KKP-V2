import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../repositories/notification_repository.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key, this.repository});

  final NotificationRepository? repository;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late final _repository = widget.repository ?? NotificationRepository();
  late Future<List<AppNotification>> _future;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _future = _loadNotifications();
  }

  Future<List<AppNotification>> _loadNotifications() =>
      _repository.getNotifications();

  void _reload() {
    setState(() {
      _future = _loadNotifications();
    });
  }

  String _errorMessage(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  void _showActionError(Object error) {
    if (!mounted) return;
    final message = _errorMessage(error);
    if (message.contains('Server sedang tidak dapat dihubungi')) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead || _updating) return;
    setState(() => _updating = true);
    try {
      await _repository.markAsRead(item.id);
      if (!mounted) return;
      setState(() {
        _future = _loadNotifications();
      });
    } catch (error) {
      _showActionError(error);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await _repository.markAllAsRead();
      if (!mounted) return;
      setState(() {
        _future = _loadNotifications();
      });
    } catch (error) {
      _showActionError(error);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang notifikasi',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Tandai semua dibaca',
            onPressed: _updating ? null : _markAllRead,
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
            final message = _errorMessage(snapshot.error!);
            final isConnectionError =
                message.contains('Server sedang tidak dapat dihubungi');
            final httpStatus =
                RegExp(r'HTTP (\d{3})').firstMatch(message)?.group(1);
            final isServerResponseError = httpStatus != null &&
                (int.tryParse(httpStatus) ?? 0) >= 500;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isConnectionError
                          ? Icons.cloud_off_outlined
                          : Icons.notifications_off_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isConnectionError
                          ? 'Koneksi ke server terputus. Periksa internet atau hubungi Admin.'
                          : isServerResponseError
                              ? 'Server menerima permintaan, tetapi gagal memuat notifikasi (HTTP $httpStatus). Coba lagi atau hubungi Admin.'
                          : 'Notifikasi gagal dimuat. Silakan coba lagi.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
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
                onTap: _updating ? null : () => _markRead(item),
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
