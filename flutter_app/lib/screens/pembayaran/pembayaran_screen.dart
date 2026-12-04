import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/payment.dart';
import '../../repositories/payment_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_client.dart';
import '../../services/print_service.dart';

class PembayaranScreen extends StatefulWidget {
  const PembayaranScreen({super.key});

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  final _api = ApiClient();
  final _repository = PaymentRepository();
  final _searchController = TextEditingController();
  late Future<List<Payment>> _future;
  String _statusFilter = 'semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _future = _loadPayments();
  }

  Future<List<Payment>> _loadPayments() => _repository.getPayments();

  void _reload() {
    setState(() {
      _future = _loadPayments();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showProofDialog(Payment payment) async {
    final proofPath = payment.proof;
    if (proofPath == null || proofPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada bukti pembayaran')));
      return;
    }
    final proofFuture = _api.download(
      'payment_proof.php',
      query: {'payment_id': payment.id.toString()},
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bukti Pembayaran'),
        content: FutureBuilder<List<int>>(
          future: proofFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 180,
                width: 260,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  snapshot.error.toString().replaceFirst('Exception: ', ''),
                ),
              );
            }
            final bytes = Uint8List.fromList(snapshot.data ?? const <int>[]);
            if (payment.proofFormat == 'pdf') {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.picture_as_pdf, size: 56, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text('Bukti pembayaran berformat PDF.'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _previewProofPdf(bytes, payment),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Buka preview PDF'),
                  ),
                ],
              );
            }
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420, maxWidth: 420),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Text('Format gambar bukti tidak dapat dibaca.'),
              ),
            );
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'))
        ],
      ),
    );
  }

  Future<void> _previewProofPdf(Uint8List bytes, Payment payment) async {
    try {
      await PrintService.previewPdfBytes(
        bytes,
        name: 'bukti-${payment.bookingCode}.pdf',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'disetujui':
        return AppTheme.success;
      case 'ditolak':
        return AppTheme.danger;
      default:
        return AppTheme.warning;
    }
  }

  String _rupiah(double amount) {
    final digits = amount.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp $grouped';
  }

  Future<void> _verifyPayment(Payment payment, String status) async {
    final action = status == 'disetujui' ? 'menyetujui' : 'menolak';
    final noteController = TextEditingController();
    final noteFormKey = GlobalKey<FormState>();
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text('${status == 'disetujui' ? 'Setujui' : 'Tolak'} pembayaran?'),
        content: Form(
          key: noteFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Anda akan $action pembayaran ini.'),
              if (status == 'ditolak') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: noteController,
                  maxLines: 3,
                  maxLength: 1000,
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Alasan penolakan wajib diisi'
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Alasan penolakan',
                    hintText: 'Contoh: bukti transfer tidak terbaca',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                if (status == 'ditolak' &&
                    !(noteFormKey.currentState?.validate() ?? false)) {
                  return;
                }
                Navigator.pop(context, noteController.text.trim());
              },
              child: const Text('Lanjutkan')),
        ],
      ),
    );
    noteController.dispose();
    if (result == null) return;
    try {
      await _repository.verifyPayment(
        paymentId: payment.id,
        status: status,
        note: result,
      );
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

  Future<void> _addPayment() async {
    late final List<Map<String, dynamic>> bookings;
    try {
      final bookingsResponse = await _api.request('booking.php');
      final allBookings = List<Map<String, dynamic>>.from(
        (bookingsResponse['data'] as List)
            .map((item) => Map<String, dynamic>.from(item as Map)),
      );
      bookings = allBookings.where((booking) {
        final total = double.tryParse('${booking['total_harga']}') ?? 0;
        final paid = double.tryParse('${booking['total_dibayar']}') ?? 0;
        final pending = booking['ada_pembayaran_pending'] == true ||
            booking['ada_pembayaran_pending'] == 1 ||
            booking['ada_pembayaran_pending']?.toString() == '1';
        return booking['status'] != 'batal' && !pending && total - paid > 0.001;
      }).toList();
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
    if (bookings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Tidak ada booking dengan sisa tagihan yang bisa dicatat'),
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();
    var bookingId = int.parse(bookings.first['id'].toString());
    var paymentMethod = 'tunai';
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Catat Pembayaran'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: bookingId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Booking'),
                    items: bookings
                        .map((item) => DropdownMenuItem<int>(
                              value: int.parse(item['id'].toString()),
                              child: Text(
                                '${item['kode_booking']} • Sisa ${_rupiah((double.tryParse('${item['total_harga']}') ?? 0) - (double.tryParse('${item['total_dibayar']}') ?? 0))}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        bookingId = value;
                        amountController.clear();
                      });
                    },
                  ),
                  Builder(builder: (context) {
                    final selected = bookings.firstWhere(
                      (item) => int.parse(item['id'].toString()) == bookingId,
                    );
                    final total =
                        double.tryParse('${selected['total_harga']}') ?? 0;
                    final paid =
                        double.tryParse('${selected['total_dibayar']}') ?? 0;
                    final remaining = (total - paid).clamp(0, total).toDouble();
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Sisa tagihan: ${_rupiah(remaining)}'),
                      ),
                    );
                  }),
                  TextFormField(
                    controller: amountController,
                    decoration:
                        const InputDecoration(labelText: 'Jumlah pembayaran'),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final amount = double.tryParse(value ?? '');
                      if (amount == null || amount <= 0) {
                        return 'Jumlah harus lebih dari Rp 0';
                      }
                      final selected = bookings.firstWhere(
                        (item) => int.parse(item['id'].toString()) == bookingId,
                      );
                      final total =
                          double.tryParse('${selected['total_harga']}') ?? 0;
                      final paid =
                          double.tryParse('${selected['total_dibayar']}') ?? 0;
                      if (amount > total - paid + 0.001) {
                        return 'Jumlah melebihi sisa tagihan';
                      }
                      return null;
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: paymentMethod,
                    decoration:
                        const InputDecoration(labelText: 'Metode pembayaran'),
                    items: const [
                      DropdownMenuItem(value: 'tunai', child: Text('Tunai')),
                      DropdownMenuItem(
                          value: 'transfer', child: Text('Transfer')),
                      DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => paymentMethod = value!),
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
                            .request('pembayaran.php', method: 'POST', body: {
                          'booking_id': bookingId,
                          'jumlah': double.parse(amountController.text),
                          'metode': paymentMethod,
                        });
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _reload();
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
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    amountController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPayment,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Payment>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat pembayaran: ${snapshot.error}'));
          }
          final payments = (snapshot.data ?? []).where((payment) {
            final query = _searchQuery.toLowerCase();
            final matchesSearch =
                payment.bookingCode.toLowerCase().contains(query) ||
                    (payment.memberName ?? '').toLowerCase().contains(query);
            final matchesStatus = _statusFilter == 'semua' ||
                (_statusFilter == 'dp' || _statusFilter == 'lunas'
                    ? payment.status == _statusFilter &&
                        payment.verificationStatus == 'disetujui'
                    : payment.verificationStatus == _statusFilter);
            return matchesSearch && matchesStatus;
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
                        DropdownMenuItem(value: 'semua', child: Text('Semua')),
                        DropdownMenuItem(
                            value: 'pending', child: Text('Menunggu')),
                        DropdownMenuItem(
                            value: 'disetujui', child: Text('Disetujui')),
                        DropdownMenuItem(
                            value: 'ditolak', child: Text('Ditolak')),
                        DropdownMenuItem(value: 'dp', child: Text('DP')),
                        DropdownMenuItem(value: 'lunas', child: Text('Lunas')),
                      ],
                      onChanged: (value) =>
                          setState(() => _statusFilter = value ?? 'semua'),
                    ),
                  ],
                ),
              ),
              if (payments.isEmpty)
                const Expanded(
                    child:
                        Center(child: Text('Tidak ada pembayaran yang cocok')))
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: payments.length,
                    itemBuilder: (context, index) {
                      final payment = payments[index];
                      final verification =
                          payment.verificationStatus ?? 'pending';
                      final statusColor = _statusColor(verification);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        statusColor.withValues(alpha: 0.14),
                                    child: Icon(Icons.payments_outlined,
                                        color: statusColor),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          payment.memberName ?? 'Pelanggan',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          payment.bookingCode,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppTheme.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Cetak nota pembayaran',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _printPayment(payment),
                                    icon: const Icon(Icons.print_outlined),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Aksi pembayaran',
                                    onSelected: (action) {
                                      switch (action) {
                                        case 'proof':
                                          _showProofDialog(payment);
                                          break;
                                        case 'approve':
                                          _verifyPayment(payment, 'disetujui');
                                          break;
                                        case 'reject':
                                          _verifyPayment(payment, 'ditolak');
                                          break;
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(
                                          value: 'proof',
                                          child: Text('Lihat bukti')),
                                      if (verification == 'pending') ...[
                                        const PopupMenuDivider(),
                                        const PopupMenuItem(
                                            value: 'approve',
                                            child: Text('Setujui')),
                                        const PopupMenuItem(
                                            value: 'reject',
                                            child: Text('Tolak')),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _PaymentBadge(
                                      label: verification.toUpperCase(),
                                      color: statusColor),
                                  _PaymentBadge(
                                      label: payment.method.toUpperCase(),
                                      color: AppTheme.info),
                                ],
                              ),
                              if (verification == 'ditolak' &&
                                  payment.note?.isNotEmpty == true) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Alasan penolakan: ${payment.note}',
                                  style: const TextStyle(
                                    color: AppTheme.danger,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _rupiah(payment.amount),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  if (payment.paidAt?.isNotEmpty == true)
                                    Flexible(
                                      child: Text(
                                        payment.paidAt!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.end,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: AppTheme.textSecondary,
                                            ),
                                      ),
                                    ),
                                ],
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

  Future<void> _printPayment(Payment payment) async {
    try {
      await PrintService.previewPayment({
        'id': payment.id,
        'kode_booking': payment.bookingCode,
        'jumlah': payment.amount,
        'metode': payment.method,
        'status': payment.status,
        'status_verifikasi': payment.verificationStatus,
        'dibayar_pada': payment.paidAt,
        'created_at': payment.createdAt,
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


class _PaymentBadge extends StatelessWidget {
  const _PaymentBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.35,
        ),
      ),
    );
  }
}
