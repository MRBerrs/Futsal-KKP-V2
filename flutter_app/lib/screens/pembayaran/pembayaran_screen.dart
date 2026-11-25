import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final imageUrl = proofPath.startsWith('http')
        ? proofPath
        : ApiClient.endpointUri(proofPath).toString();
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('token');
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bukti Pembayaran'),
        content: payment.proofFormat == 'pdf'
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.picture_as_pdf, size: 56, color: Colors.red),
                  SizedBox(height: 12),
                  Text('Bukti ini berformat PDF. Preview PDF belum tersedia.'),
                ],
              )
            : Image.network(
                imageUrl,
                headers: ApiClient.headers(token: token),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Text('Bukti tidak dapat dimuat'),
              ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'))
        ],
      ),
    );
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
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text('${status == 'disetujui' ? 'Setujui' : 'Tolak'} pembayaran?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anda akan $action pembayaran ini.'),
            if (status == 'ditolak') ...[
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan penolakan',
                  hintText: 'Contoh: bukti transfer tidak terbaca',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(context, noteController.text.trim()),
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
    final bookingsResponse = await _api.request('booking.php');
    final bookings = List<Map<String, dynamic>>.from(
      (bookingsResponse['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );
    if (!mounted) return;
    if (bookings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada booking yang dapat dibayar')),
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
                    decoration: const InputDecoration(labelText: 'Booking'),
                    items: bookings
                        .map((item) => DropdownMenuItem<int>(
                              value: int.parse(item['id'].toString()),
                              child: Text(item['kode_booking'].toString()),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => bookingId = value!),
                  ),
                  TextFormField(
                    controller: amountController,
                    decoration:
                        const InputDecoration(labelText: 'Jumlah pembayaran'),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final amount = double.tryParse(value ?? '');
                      return amount == null || amount <= 0
                          ? 'Jumlah tidak valid'
                          : null;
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
                                  PopupMenuButton<String>(
                                    tooltip: 'Aksi pembayaran',
                                    onSelected: (action) {
                                      switch (action) {
                                        case 'proof':
                                          _showProofDialog(payment);
                                          break;
                                        case 'print':
                                          PrintService.previewPayment({
                                            'kode_booking': payment.bookingCode,
                                            'jumlah': payment.amount,
                                            'metode': payment.method,
                                            'status': payment.status,
                                            'dibayar_pada': payment.paidAt,
                                          });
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
                                      const PopupMenuItem(
                                          value: 'print',
                                          child: Text('Cetak nota')),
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
