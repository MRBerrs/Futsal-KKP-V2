import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../repositories/booking_repository.dart';
import '../../core/theme/app_theme.dart';
import 'customer_payment_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final _repository = BookingRepository();
  late Future<List<Booking>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadBookings();
  }

  Future<List<Booking>> _loadBookings() => _repository.getMyBookings();

  void _reload() {
    setState(() {
      _future = _loadBookings();
    });
  }

  Future<void> _cancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan booking?'),
        content: Text('Booking ${booking.code} akan dibatalkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tidak')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Batalkan')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.cancelBooking(booking.id);
      if (!mounted) return;
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _openPayment(Booking booking) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => CustomerPaymentScreen(booking: booking)),
    );
    if (!mounted || submitted != true) return;
    _reload();
  }

  Color _bookingStatusColor(String status) {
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

  Color _paymentStatusColor(String status) {
    switch (status) {
      case 'lunas':
        return AppTheme.success;
      case 'dp':
        return AppTheme.warning;
      default:
        return AppTheme.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Saya'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang booking',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Booking>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat booking: ${snapshot.error}'));
          }
          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('Belum ada riwayat booking'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final status = booking.status;
              final canCancel = !['selesai', 'batal'].contains(status) &&
                  booking.date.compareTo(
                          DateTime.now().toIso8601String().substring(0, 10)) >
                      0;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(booking.code,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Chip(
                                label: Text(status.toUpperCase()),
                                backgroundColor: _bookingStatusColor(status)
                                    .withValues(alpha: 0.16),
                                labelStyle: TextStyle(
                                  color: _bookingStatusColor(status),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ]),
                        const SizedBox(height: 8),
                        Text('${booking.fieldName ?? '-'} • ${booking.date}'),
                        Text(
                            '${booking.startTime ?? '-'} - ${booking.endTime ?? '-'}'),
                        Row(
                          children: [
                            const Text('Pembayaran: '),
                            Chip(
                              label: Text(
                                  (booking.paymentStatus ?? 'belum_bayar')
                                      .toUpperCase()),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: _paymentStatusColor(
                                booking.paymentStatus ?? 'belum_bayar',
                              ).withValues(alpha: 0.16),
                              labelStyle: TextStyle(
                                color: _paymentStatusColor(
                                  booking.paymentStatus ?? 'belum_bayar',
                                ),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (booking.paymentStatus != 'lunas' &&
                                booking.paymentVerification != 'pending')
                              TextButton.icon(
                                onPressed: () => _openPayment(booking),
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('Bayar'),
                              ),
                            if (booking.paymentVerification == 'pending')
                              Text(
                                'Menunggu verifikasi',
                                style: TextStyle(
                                  color: _paymentStatusColor('dp'),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (canCancel)
                              TextButton.icon(
                                onPressed: () => _cancel(booking),
                                icon: const Icon(Icons.cancel_outlined),
                                label: const Text('Batalkan'),
                              ),
                          ],
                        ),
                      ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
