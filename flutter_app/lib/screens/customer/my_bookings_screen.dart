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
    final formKey = GlobalKey<FormState>();
    var reason = '';
    var bank = '';
    var accountName = '';
    var accountNumber = '';
    final needsRefundDestination = booking.totalPaid > 0 ||
        booking.hasPendingPayment ||
        booking.paymentVerification == 'pending';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Ajukan pembatalan'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Booking ${booking.code} tetap aktif sampai Admin memberi keputusan.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                maxLength: 1000,
                decoration: const InputDecoration(labelText: 'Alasan'),
                onChanged: (value) => reason = value,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Alasan pembatalan wajib diisi'
                    : null,
              ),
              if (needsRefundDestination) ...[
                const SizedBox(height: 8),
                Text(
                  'Pembayaran terverifikasi: ${_rupiah(booking.totalPaid)}. Isi rekening tujuan refund.',
                ),
                const SizedBox(height: 8),
                TextFormField(
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Bank tujuan'),
                  onChanged: (value) => bank = value,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bank tujuan wajib diisi'
                      : null,
                ),
                TextFormField(
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Nama pemilik rekening',
                  ),
                  onChanged: (value) => accountName = value,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama pemilik rekening wajib diisi'
                      : null,
                ),
                TextFormField(
                  maxLength: 64,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nomor rekening',
                  ),
                  onChanged: (value) => accountNumber = value,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nomor rekening wajib diisi'
                      : null,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Kirim permintaan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.cancelBooking(
        booking.id,
        reason: reason,
        bankName: needsRefundDestination ? bank : null,
        accountName: needsRefundDestination ? accountName : null,
        accountNumber: needsRefundDestination ? accountNumber : null,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Permintaan dikirim. Booking menunggu persetujuan Admin.'),
        ),
      );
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

  String _rupiah(double amount) {
    final digits = amount.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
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
                    !['pending', 'disetujui']
                        .contains(booking.cancellationStatus) &&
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
                          if (booking.cancellationStatus == 'pending')
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Menunggu persetujuan Admin. Booking tetap aktif sampai keputusan dibuat.',
                                    style: TextStyle(
                                      color: _paymentStatusColor('pending'),
                                    ),
                                  ),
                                  if (booking.cancellationReason?.isNotEmpty ==
                                      true)
                                    Text(
                                        'Alasan: ${booking.cancellationReason}'),
                                ],
                              ),
                            ),
                          if (booking.cancellationStatus == 'disetujui') ...[
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text('Pembatalan disetujui'),
                            ),
                            if (booking.refundStatus == 'menunggu')
                              Text(
                                'Refund menunggu: ${_rupiah(booking.refundAmount)}',
                              )
                            else if (booking.refundStatus == 'dikembalikan')
                              Text(
                                'Refund dikembalikan: ${_rupiah(booking.refundAmount)}',
                              ),
                          ],
                          if (booking.cancellationStatus == 'ditolak')
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Permintaan pembatalan ditolak${booking.cancellationNote?.isNotEmpty == true ? ': ${booking.cancellationNote}' : ''}',
                                style: const TextStyle(color: AppTheme.danger),
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (booking.cancellationStatus != 'pending' &&
                                  booking.paymentStatus != 'lunas' &&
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
                                  label: const Text('Ajukan pembatalan'),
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
