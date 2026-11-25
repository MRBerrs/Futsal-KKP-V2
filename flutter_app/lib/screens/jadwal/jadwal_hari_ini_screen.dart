import 'package:flutter/material.dart';

import '../../models/today_schedule.dart';
import '../../repositories/today_schedule_repository.dart';
import '../../core/theme/app_theme.dart';

class JadwalHariIniScreen extends StatefulWidget {
  const JadwalHariIniScreen({super.key});

  @override
  State<JadwalHariIniScreen> createState() => _JadwalHariIniScreenState();
}

class _JadwalHariIniScreenState extends State<JadwalHariIniScreen> {
  final _repository = TodayScheduleRepository();
  late Future<List<TodaySchedule>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSchedule();
  }

  Future<List<TodaySchedule>> _loadSchedule() =>
      _repository.getTodaySchedules();

  String _shortTime(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;

  void _reload() {
    setState(() {
      _future = _loadSchedule();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Hari Ini'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))
        ],
      ),
      body: FutureBuilder<List<TodaySchedule>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat jadwal: ${snapshot.error}'));
          }

          final schedules = snapshot.data ?? [];
          if (schedules.isEmpty) {
            return const Center(child: Text('Belum ada jadwal aktif'));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: schedules.length,
              itemBuilder: (context, index) {
                final item = schedules[index];
                final available = item.isAvailable;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: available
                          ? AppTheme.success.withValues(alpha: 0.12)
                          : AppTheme.danger.withValues(alpha: 0.12),
                      child: Icon(
                        available ? Icons.check : Icons.event_busy,
                        color: available ? AppTheme.success : AppTheme.danger,
                      ),
                    ),
                    title: Text(
                      item.fieldName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${_shortTime(item.startTime)} - ${_shortTime(item.endTime)}\n'
                      '${available ? 'Tersedia' : 'Terpesan'}'
                      '${!available && item.bookingCode != null ? ' | ${item.bookingCode}' : ''}'
                      '${!available && item.bookingStatus != null ? ' | ${item.bookingStatus!.toUpperCase()}' : ''}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      available ? 'TERSEDIA' : 'TERPESAN',
                      style: TextStyle(
                        color: available ? AppTheme.success : AppTheme.danger,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
