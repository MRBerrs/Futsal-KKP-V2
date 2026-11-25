import 'package:flutter/material.dart';

import '../../models/field.dart';
import '../../models/booking.dart';
import '../../models/schedule.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../core/theme/app_theme.dart';
import 'customer_payment_screen.dart';

class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({
    super.key,
    required this.field,
    this.bookingRepository,
    this.scheduleRepository,
    this.initialDate,
  });

  final Field field;
  final BookingRepository? bookingRepository;
  final ScheduleRepository? scheduleRepository;
  final DateTime? initialDate;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  late final _bookingRepository =
      widget.bookingRepository ?? BookingRepository();
  late final _scheduleRepository =
      widget.scheduleRepository ?? ScheduleRepository();
  late Future<List<Schedule>> _schedules;
  DateTime _date = DateTime.now();
  int? _scheduleId;
  Schedule? _selectedSchedule;
  double _duration = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) _date = widget.initialDate!;
    _schedules = _loadSchedules();
  }

  Future<List<Schedule>> _loadSchedules() => _scheduleRepository.getSchedules(
        fieldId: widget.field.id,
        date: _dateValue(),
      );

  void _reloadSchedules() {
    setState(() {
      _scheduleId = null;
      _selectedSchedule = null;
      _schedules = _loadSchedules();
    });
  }

  bool _isBookingConflict(String message) =>
      message.toLowerCase().contains('sudah dipesan') ||
      message.toLowerCase().contains('slot tidak tersedia');

  String _dateValue() => _date.toIso8601String().substring(0, 10);

  String _rupiah(num value) {
    final digits = value.toStringAsFixed(0);
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $formatted';
  }

  String _shortTime(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;

  String _displayDate() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${_date.day} ${months[_date.month - 1]} ${_date.year}';
  }

  bool _isPastToday(Schedule schedule) {
    final now = DateTime.now();
    if (_date.year != now.year ||
        _date.month != now.month ||
        _date.day != now.day) {
      return false;
    }
    final parts = schedule.startTime.split(':');
    if (parts.length < 2) return false;
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      int.tryParse(parts[0]) ?? 0,
      int.tryParse(parts[1]) ?? 0,
    );
    return !start.isAfter(now);
  }

  Future<void> _submit() async {
    if (_scheduleId == null) return;
    setState(() => _saving = true);
    try {
      final response = await _bookingRepository.createCustomerBooking(
        fieldId: widget.field.id,
        scheduleId: _scheduleId!,
        date: _dateValue(),
        duration: _duration,
      );
      if (!mounted) return;
      final data = Map<String, dynamic>.from(response['data'] as Map);
      final schedule = _selectedSchedule;
      if (schedule == null) {
        throw Exception('Jadwal terpilih tidak ditemukan. Muat ulang jadwal.');
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CustomerPaymentScreen(
            booking: Booking(
              id: int.tryParse('${data['id']}') ?? 0,
              code: data['kode_booking']?.toString() ?? '-',
              date: _dateValue(),
              status: data['status']?.toString() ?? 'pending',
              fieldName: widget.field.name,
              startTime: schedule.startTime,
              endTime: _endTimeAfterDuration(schedule.startTime, _duration),
              duration: _duration,
              totalPrice: double.tryParse('${data['total_harga']}') ??
                  widget.field.pricePerHour * _duration,
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        final message = error.toString().replaceFirst('Exception: ', '');
        if (_isBookingConflict(message)) {
          _reloadSchedules();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Slot sudah tidak tersedia. Pilih slot lain.'),
            ),
          );
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _endTimeAfterDuration(String startTime, double duration) {
    final parts = startTime.split(':');
    final startHour = int.tryParse(parts.first) ?? 0;
    final totalMinutes = (startHour * 60 + duration * 60).round();
    final hour = (totalMinutes ~/ 60) % 24;
    final minute = totalMinutes % 60;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:00';
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.field.pricePerHour;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Lapangan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.field.name,
              style: Theme.of(context).textTheme.headlineSmall),
          Text('${_rupiah(price)} / jam'),
          const SizedBox(height: 24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Tanggal bermain: ${_displayDate()}'),
            trailing: const Icon(Icons.calendar_month),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (picked != null) {
                setState(() {
                  _date = picked;
                  _scheduleId = null;
                  _selectedSchedule = null;
                  _schedules = _loadSchedules();
                });
              }
            },
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Schedule>>(
            future: _schedules,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jadwal belum bisa dimuat.'),
                    TextButton.icon(
                      onPressed: _reloadSchedules,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                );
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              final schedules = snapshot.data!;
              if (schedules.isEmpty) {
                return _ScheduleAvailabilityNotice(
                  icon: Icons.event_busy_outlined,
                  title: 'Belum ada slot jadwal untuk tanggal ini.',
                  description: 'Coba muat ulang atau pilih tanggal lain.',
                  actionLabel: 'Muat ulang jadwal',
                  onPressed: _reloadSchedules,
                );
              }
              final hasAvailableSlot = schedules.any(
                (schedule) => schedule.isAvailable && !_isPastToday(schedule),
              );
              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 900
                      ? 5
                      : constraints.maxWidth >= 680
                          ? 4
                          : constraints.maxWidth >= 420
                              ? 3
                              : 2;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!hasAvailableSlot) ...[
                        _ScheduleAvailabilityNotice(
                          icon: Icons.event_busy_outlined,
                          title: 'Tidak ada slot tersedia pada tanggal ini.',
                          description:
                              'Pilih tanggal lain atau muat ulang jadwal.',
                          actionLabel: 'Muat ulang jadwal',
                          onPressed: _reloadSchedules,
                        ),
                        const SizedBox(height: 14),
                      ],
                      const Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          _SlotLegend(
                              label: 'Tersedia', color: AppTheme.success),
                          _SlotLegend(
                              label: 'Terpesan', color: AppTheme.danger),
                          _SlotLegend(
                              label: 'Sudah lewat',
                              color: AppTheme.textSecondary),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: schedules.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent: 52,
                        ),
                        itemBuilder: (context, index) {
                          final item = schedules[index];
                          final selected = _scheduleId == item.id;
                          final past = _isPastToday(item);
                          final canSelect = item.isAvailable && !past;
                          final statusColor = !item.isAvailable
                              ? AppTheme.danger
                              : past
                                  ? AppTheme.textSecondary
                                  : AppTheme.success;
                          final background = selected
                              ? AppTheme.accentLime
                              : !item.isAvailable
                                  ? AppTheme.danger.withValues(alpha: 0.10)
                                  : past
                                      ? AppTheme.surfaceDark
                                      : AppTheme.success
                                          .withValues(alpha: 0.10);
                          return Semantics(
                            button: true,
                            enabled: canSelect,
                            label:
                                '${_shortTime(item.startTime)} sampai ${_shortTime(item.endTime)}, ${!item.isAvailable ? 'terpesan' : past ? 'sudah lewat' : 'tersedia'}',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: ValueKey('booking-slot-${item.id}'),
                                onTap: canSelect
                                    ? () => setState(() {
                                          _scheduleId = item.id;
                                          _selectedSchedule = item;
                                        })
                                    : null,
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  alignment: Alignment.center,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: background,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? AppTheme.accentLime
                                          : statusColor.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  child: Text(
                                    '${_shortTime(item.startTime)} - ${_shortTime(item.endTime)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: selected
                                          ? AppTheme.bgDark
                                          : statusColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<double>(
            initialValue: _duration,
            decoration: const InputDecoration(labelText: 'Durasi main'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('1 jam')),
              DropdownMenuItem(value: 2, child: Text('2 jam')),
              DropdownMenuItem(value: 3, child: Text('3 jam')),
              DropdownMenuItem(value: 4, child: Text('4 jam')),
            ],
            onChanged: (value) => setState(() => _duration = value ?? 1),
          ),
          const SizedBox(height: 24),
          Text(
            'Total: ${_rupiah(widget.field.pricePerHour * _duration)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _saving || _scheduleId == null ? null : _submit,
            icon: const Icon(Icons.check),
            label: Text(_saving ? 'Menyimpan...' : 'Konfirmasi Booking'),
          ),
        ],
      ),
    );
  }
}

class _SlotLegend extends StatelessWidget {
  const _SlotLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _ScheduleAvailabilityNotice extends StatelessWidget {
  const _ScheduleAvailabilityNotice({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(description),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('refresh-booking-schedules'),
              onPressed: onPressed,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}
