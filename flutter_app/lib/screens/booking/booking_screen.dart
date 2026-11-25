import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../repositories/booking_repository.dart';
import '../../services/api_client.dart';
import '../../services/print_service.dart';
import '../../core/theme/app_theme.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _api = ApiClient();
  final _repository = BookingRepository();
  final _searchController = TextEditingController();
  late Future<List<Booking>> _bookings;
  String _searchQuery = '';
  String _statusFilter = 'semua';

  @override
  void initState() {
    super.initState();
    _bookings = _loadBookings();
  }

  Future<List<Booking>> _loadBookings() => _repository.getAllBookings();

  void _reload() {
    setState(() {
      _bookings = _loadBookings();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'konfirmasi':
        return AppTheme.success;
      case 'selesai':
        return AppTheme.info;
      case 'batal':
        return AppTheme.danger;
      default:
        return AppTheme.warning;
    }
  }

  Future<List<Map<String, dynamic>>> _loadOptions(String endpoint) async {
    final response = await _api.request(endpoint);
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Format data pilihan booking tidak valid');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  bool _isMemberActive(Map<String, dynamic> item) =>
      item['aktif'] == null ||
      item['aktif'] == true ||
      item['aktif'] == 1 ||
      item['aktif']?.toString() == '1';

  bool _isFieldActive(Map<String, dynamic> item) =>
      (item['status']?.toString().toLowerCase() ?? 'aktif') == 'aktif';

  Future<void> _addBooking() async {
    late final List<Map<String, dynamic>> members;
    late final List<Map<String, dynamic>> fields;
    late final List<Map<String, dynamic>> schedules;
    try {
      final options = await Future.wait([
        _loadOptions('members.php'),
        _loadOptions('lapangan.php'),
        _loadOptions('jadwal.php'),
      ]);
      members = options[0].where(_isMemberActive).toList();
      fields = options[1].where(_isFieldActive).toList();
      schedules = options[2];
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
      return;
    }
    if (!mounted) return;
    if (members.isEmpty || fields.isEmpty || schedules.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tambahkan member aktif, lapangan aktif, dan jadwal sebelum membuat booking.',
          ),
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    var memberId = int.parse(members.first['id'].toString());
    var fieldId = int.parse(fields.first['id'].toString());
    var scheduleId = int.parse(schedules.first['id'].toString());
    var selectedDate = DateTime.now();
    var duration = 1.0;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Tambah Booking'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: memberId,
                    decoration: const InputDecoration(labelText: 'Member'),
                    items: members
                        .map((item) => DropdownMenuItem<int>(
                              value: int.parse(item['id'].toString()),
                              child: Text(item['nama'].toString()),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => memberId = value!),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: fieldId,
                    decoration: const InputDecoration(labelText: 'Lapangan'),
                    items: fields
                        .map((item) => DropdownMenuItem<int>(
                              value: int.parse(item['id'].toString()),
                              child: Text(item['nama'].toString()),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => fieldId = value!),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: scheduleId,
                    decoration: const InputDecoration(labelText: 'Jadwal'),
                    items: schedules
                        .map((item) => DropdownMenuItem<int>(
                              value: int.parse(item['id'].toString()),
                              child: Text(
                                  '${item['jam_mulai']} - ${item['jam_selesai']}'),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => scheduleId = value!),
                  ),
                  DropdownButtonFormField<double>(
                    initialValue: duration,
                    decoration: const InputDecoration(labelText: 'Durasi'),
                    items: const [1, 2, 3, 4]
                        .map((hours) => DropdownMenuItem<double>(
                              value: hours.toDouble(),
                              child: Text('$hours jam'),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => duration = value ?? 1),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                        'Tanggal: ${selectedDate.toIso8601String().substring(0, 10)}'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setDialogState(() => selectedDate = date);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _api
                            .request('booking.php', method: 'POST', body: {
                          'member_id': memberId,
                          'lapangan_id': fieldId,
                          'jadwal_id': scheduleId,
                          'tanggal_main':
                              selectedDate.toIso8601String().substring(0, 10),
                          'durasi_jam': duration,
                        });
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _reload();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Booking berhasil dibuat')),
                        );
                      } catch (error) {
                        if (!mounted || !dialogContext.mounted) return;
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(error
                                  .toString()
                                  .replaceFirst('Exception: ', ''))),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeStatus(Booking booking) async {
    const statuses = ['pending', 'konfirmasi', 'selesai', 'batal'];
    var selected = booking.status;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah Status Booking'),
        content: StatefulBuilder(
          builder: (context, setState) => DropdownButton<String>(
            value: selected,
            isExpanded: true,
            items: statuses
                .map((status) => DropdownMenuItem(
                      value: status,
                      child: Text(status.toUpperCase()),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => selected = value);
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (result == null || result == booking.status) return;
    try {
      await _repository.updateStatus(bookingId: booking.id, status: result);
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBooking,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Booking>>(
        future: _bookings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat booking: ${snapshot.error}'));
          }
          final allItems = snapshot.data ?? [];
          final query = _searchQuery.toLowerCase();
          final items = allItems.where((booking) {
            final matchesText = booking.code.toLowerCase().contains(query) ||
                (booking.memberName ?? '').toLowerCase().contains(query);
            final matchesStatus =
                _statusFilter == 'semua' || booking.status == _statusFilter;
            return matchesText && matchesStatus;
          }).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Cari kode booking atau member',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) =>
                          setState(() => _searchQuery = value.trim()),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _statusFilter,
                      decoration:
                          const InputDecoration(labelText: 'Filter status'),
                      items: const [
                        DropdownMenuItem(
                            value: 'semua', child: Text('Semua status')),
                        DropdownMenuItem(
                            value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(
                            value: 'konfirmasi', child: Text('Konfirmasi')),
                        DropdownMenuItem(
                            value: 'selesai', child: Text('Selesai')),
                        DropdownMenuItem(value: 'batal', child: Text('Batal')),
                      ],
                      onChanged: (value) =>
                          setState(() => _statusFilter = value ?? 'semua'),
                    ),
                  ],
                ),
              ),
              if (items.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(allItems.isEmpty
                        ? 'Belum ada booking'
                        : 'Booking tidak ditemukan'),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final booking = items[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      booking.code,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Cetak faktur booking',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _printInvoice(booking),
                                    icon: const Icon(Icons.print_outlined),
                                  ),
                                ],
                              ),
                              Text(booking.memberName ??
                                  'Member tidak diketahui'),
                              const SizedBox(height: 4),
                              Text(
                                '${booking.fieldName ?? '-'} • ${booking.date}',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ActionChip(
                                onPressed: () => _changeStatus(booking),
                                label: Text(booking.status.toUpperCase()),
                                backgroundColor: _statusColor(booking.status)
                                    .withValues(alpha: 0.16),
                                labelStyle: TextStyle(
                                  color: _statusColor(booking.status),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _printInvoice(Booking booking) async {
    try {
      await PrintService.previewInvoice({
        'kode_booking': booking.code,
        'nama_member': booking.memberName,
        'nama_lapangan': booking.fieldName,
        'tanggal_main': booking.date,
        'jam_mulai': booking.startTime,
        'jam_selesai': booking.endTime,
        'durasi_jam': booking.duration,
        'status': booking.status,
        'total_harga': booking.totalPrice,
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }
}
