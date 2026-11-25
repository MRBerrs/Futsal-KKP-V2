import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../repositories/booking_repository.dart';
import '../../core/theme/app_theme.dart';
import 'customer_payment_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key, this.repository});

  final BookingRepository? repository;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with WidgetsBindingObserver {
  late final BookingRepository _repository =
      widget.repository ?? BookingRepository();
  late Future<List<Booking>> _future;
  Timer? _refreshTimer;
  bool _refreshInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _future = _loadBookings();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_refreshBookings()),
    );
  }

  Future<List<Booking>> _loadBookings() async {
    _refreshInProgress = true;
    try {
      return await _repository.getMyBookings();
    } finally {
      _refreshInProgress = false;
    }
  }

  void _reload() {
    unawaited(_refreshBookings());
  }

  Future<void> _refreshBookings() async {
    if (!mounted || _refreshInProgress) return;
    final next = _loadBookings();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // Keep the last displayed bookings during a temporary connection error.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshBookings());
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
      case 'ditolak':
        return AppTheme.danger;
      case 'pending':
      case 'menunggu verifikasi':
        return AppTheme.warning;
      default:
        return AppTheme.info;
    }
  }

  String _paymentStatusLabel(Booking booking) {
    if (booking.paymentVerification == 'pending') {
      return 'menunggu verifikasi';
    }
    if (booking.paymentVerification == 'ditolak') return 'ditolak';
    return booking.paymentStatus ?? 'belum_bayar';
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
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && !snapshot.hasData) {
            return Center(
                child: Text('Gagal memuat booking: ${snapshot.error}'));
          }
          final bookings = snapshot.data ?? [];
          if (bookings.isEmpty) {
            return const Center(child: Text('Belum ada riwayat booking'));
          }
          return RefreshIndicator(
            onRefresh: _refreshBookings,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: bookings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final booking = bookings[index];
                final status = booking.status;
                final paymentStatus = _paymentStatusLabel(booking);
                final canCancel = !['selesai', 'batal'].contains(status) &&
                    !['dp', 'lunas'].contains(booking.paymentStatus) &&
                    booking.paymentVerification != 'pending' &&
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
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              const Text('Pembayaran:'),
                              Chip(
                                label: Text(paymentStatus.toUpperCase()),
                                visualDensity: VisualDensity.compact,
                                backgroundColor:
                                    _paymentStatusColor(paymentStatus)
                                        .withValues(alpha: 0.16),
                                labelStyle: TextStyle(
                                  color: _paymentStatusColor(paymentStatus),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          if (booking.paymentVerification == 'ditolak' &&
                              booking.paymentNote?.isNotEmpty == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Alasan Admin: ${booking.paymentNote}',
                                style: const TextStyle(color: AppTheme.danger),
                              ),
                            ),
                          if (booking.paymentVerification == 'pending' ||
                              booking.paymentStatus == 'dp' ||
                              booking.paymentStatus == 'lunas')
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Untuk membatalkan booking yang memiliki pembayaran, hubungi Admin.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (booking.paymentStatus != 'lunas' &&
                                  booking.paymentVerification != 'pending' &&
                                  status != 'batal' &&
                                  status != 'selesai')
                                TextButton.icon(
                                  onPressed: () => _openPayment(booking),
                                  icon: const Icon(Icons.payments_outlined),
                                  label: Text(
                                    booking.paymentVerification == 'ditolak'
                                        ? 'Bayar ulang'
                                        : 'Bayar',
                                  ),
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
            ),
          );
        },
      ),
    );
  }
}
