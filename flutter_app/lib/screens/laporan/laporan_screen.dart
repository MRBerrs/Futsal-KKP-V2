import 'package:flutter/material.dart';

import '../../models/report.dart';
import '../../repositories/report_repository.dart';
import '../../services/print_service.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  final _repository = ReportRepository();
  late Future<ReportSummary> _future;
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();

  @override
  void initState() {
    super.initState();
    _future = _loadReport();
  }

  String _date(DateTime value) => value.toIso8601String().substring(0, 10);

  Future<ReportSummary> _loadReport() => _repository.getSummary(
        from: _date(_from),
        to: _date(_to),
      );

  void _reload() {
    setState(() {
      _future = _loadReport();
    });
  }

  Future<void> _printRevenue() async {
    try {
      final report = await _loadReport();
      await PrintService.previewRevenueReport({
        'booking': {
          'total_booking': report.totalBooking,
          'nilai_booking': report.bookingValue,
        },
        'pembayaran': {
          'total_transaksi': report.totalPayments,
          'total_pembayaran': report.paymentValue,
          'total_pengembalian': report.refundValue,
          'pendapatan_bersih': report.netRevenue,
        },
        'lapangan_paling_digunakan': report.fieldUsage
            .map((item) => {
                  'nama': item.name,
                  'total_booking': item.totalBooking,
                  'total_jam': item.totalHours,
                })
            .toList(),
      }, '${_date(_from)} s.d. ${_date(_to)}');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _printBookings() async {
    try {
      final bookings = await _repository.getDetail(
        type: 'booking',
        from: _date(_from),
        to: _date(_to),
      );
      await PrintService.previewBookingReport(
        bookings,
        '${_date(_from)} s.d. ${_date(_to)}',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<List<Map<String, dynamic>>> _loadDetailReport(String type) async {
    return _repository.getDetail(
      type: type,
      from: _date(_from),
      to: _date(_to),
    );
  }

  Future<void> _printCustomerReport() async {
    try {
      final data = await _loadDetailReport('pelanggan');
      await PrintService.previewCustomerReport(
          data, '${_date(_from)} s.d. ${_date(_to)}');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    }
  }

  Future<void> _printPaymentReport() async {
    try {
      final data = await _loadDetailReport('pembayaran');
      await PrintService.previewPaymentReport(
          data, '${_date(_from)} s.d. ${_date(_to)}');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    }
  }

  Future<void> _pickDate(bool isFrom) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null) return;
    if (!mounted) return;
    setState(() {
      if (isFrom) {
        _from = selected;
        if (_from.isAfter(_to)) _to = _from;
      } else {
        _to = selected;
        if (_to.isBefore(_from)) _from = _to;
      }
      _future = _loadReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Cetak laporan',
            icon: const Icon(Icons.print_outlined),
            onSelected: (value) {
              switch (value) {
                case 'booking':
                  _printBookings();
                  break;
                case 'pendapatan':
                  _printRevenue();
                  break;
                case 'pelanggan':
                  _printCustomerReport();
                  break;
                case 'pembayaran':
                  _printPaymentReport();
                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'booking',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.print_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Laporan booking'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pendapatan',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.print_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Laporan pendapatan'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pelanggan',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.print_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Laporan pelanggan'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pembayaran',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.print_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Laporan pembayaran'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<ReportSummary>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat laporan: ${snapshot.error}'));
          }
          final report = snapshot.data;
          if (report == null) {
            return const Center(child: Text('Data laporan kosong'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                      child: OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_date(_from)),
                  )),
                  const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('s.d.')),
                  Expanded(
                      child: OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_date(_to)),
                  )),
                ],
              ),
              const SizedBox(height: 20),
              _ReportCard(
                title: 'Pendapatan dan Booking',
                icon: Icons.event_available,
                values: {
                  'Total booking': report.totalBooking,
                  'Nilai booking':
                      'Rp ${report.bookingValue.toStringAsFixed(0)}',
                },
              ),
              _ReportCard(
                title: 'Rekap Pembayaran',
                icon: Icons.payments,
                values: {
                  'Total transaksi': report.totalPayments,
                  'Pembayaran masuk':
                      'Rp ${report.paymentValue.toStringAsFixed(0)}',
                  'Dana dikembalikan':
                      'Rp ${report.refundValue.toStringAsFixed(0)}',
                  'Pendapatan bersih':
                      'Rp ${report.netRevenue.toStringAsFixed(0)}',
                },
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.bar_chart),
                        const SizedBox(width: 8),
                        Text('Lapangan Paling Digunakan',
                            style: Theme.of(context).textTheme.titleMedium),
                      ]),
                      const Divider(),
                      if (report.fieldUsage.isEmpty)
                        const Text('Belum ada data penggunaan lapangan')
                      else
                        ...report.fieldUsage.map((field) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(field.name),
                              subtitle:
                                  Text('${field.totalHours} jam penggunaan'),
                              trailing: Text('${field.totalBooking} booking'),
                            )),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(
      {required this.title, required this.icon, required this.values});

  final String title;
  final IconData icon;
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium)
            ]),
            const Divider(),
            ...values.entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key),
                        Text(entry.value.toString())
                      ]),
                )),
          ],
        ),
      ),
    );
  }
}
