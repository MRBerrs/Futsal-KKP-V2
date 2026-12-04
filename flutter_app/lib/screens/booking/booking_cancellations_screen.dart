import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/booking_cancellation.dart';
import '../../repositories/booking_cancellation_repository.dart';

class BookingCancellationsScreen extends StatefulWidget {
  const BookingCancellationsScreen({super.key, this.repository});

  final BookingCancellationRepository? repository;

  @override
  State<BookingCancellationsScreen> createState() =>
      _BookingCancellationsScreenState();
}

class _BookingCancellationsScreenState
    extends State<BookingCancellationsScreen> {
  late final BookingCancellationRepository _repository =
      widget.repository ?? BookingCancellationRepository();
  late Future<List<BookingCancellation>> _future = _repository.getRequests();

  void _reload() {
    setState(() => _future = _repository.getRequests());
  }

  Future<void> _process(BookingCancellation request, String action) async {
    var note = '';
    final isReject = action == 'tolak';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isReject ? 'Tolak pembatalan?' : 'Setujui pembatalan?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Booking ${request.bookingCode}'),
            if (isReject) ...[
              const SizedBox(height: 12),
              TextField(
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Alasan penolakan',
                ),
                onChanged: (value) => note = value,
              ),
            ] else if (request.totalPaid > 0) ...[
              const SizedBox(height: 12),
              Text('Refund manual: ${_rupiah(request.totalPaid)}'),
              const Text(
                'Transfer dana ke rekening pelanggan. Setelah transfer berhasil, catat nomor referensinya.',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () {
              if (isReject && note.trim().isEmpty) return;
              Navigator.pop(dialogContext, true);
            },
            child: Text(isReject ? 'Tolak pembatalan' : 'Setujui pembatalan'),
          ),
        ],
      ),
    );
    note = note.trim();
    if (confirmed != true) return;

    try {
      await _repository.decide(
        requestId: request.id,
        action: action,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isReject
              ? 'Permintaan pembatalan ditolak.'
              : 'Pembatalan disetujui. Refund dicatat untuk diproses manual.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_errorText(error))),
      );
    }
  }

  Future<void> _completeRefund(BookingCancellation request) async {
    final formKey = GlobalKey<FormState>();
    var reference = '';
    var note = '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi refund'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Nominal: ${_rupiah(request.refundAmount)}'),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('refund-reference'),
                maxLength: 120,
                decoration: const InputDecoration(
                    labelText: 'Nomor referensi transfer'),
                onChanged: (value) => reference = value,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nomor referensi wajib diisi'
                    : null,
              ),
              TextFormField(
                maxLength: 1000,
                decoration:
                    const InputDecoration(labelText: 'Catatan (opsional)'),
                onChanged: (value) => note = value,
              ),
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
            child: const Text('Simpan status refund'),
          ),
        ],
      ),
    );
    reference = reference.trim();
    note = note.trim();
    if (saved != true) return;

    try {
      await _repository.decide(
        requestId: request.id,
        action: 'refund_selesai',
        reference: reference,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status refund berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_errorText(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembatalan Booking'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<BookingCancellation>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                  'Gagal memuat permintaan: ${_errorText(snapshot.error!)}'),
            );
          }
          final requests = snapshot.data ?? const <BookingCancellation>[];
          if (requests.isEmpty) {
            return const Center(
                child: Text('Belum ada permintaan pembatalan.'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _requestCard(requests[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _requestCard(BookingCancellation request) {
    final waiting = request.status == 'pending';
    final refundWaiting = request.refundStatus == 'menunggu';
    final statusColor = waiting
        ? AppTheme.warning
        : request.status == 'disetujui'
            ? AppTheme.success
            : AppTheme.danger;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(request.bookingCode,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Chip(
                  label: Text(request.status.toUpperCase()),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: statusColor.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text('${request.memberName} · ${request.fieldName}'),
            Text('${request.date} · ${request.startTime} - ${request.endTime}'),
            const SizedBox(height: 8),
            Text('Alasan: ${request.reason}'),
            if (request.totalPaid > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  waiting
                      ? 'Refund setelah disetujui: ${_rupiah(request.totalPaid)}'
                      : 'Nominal refund: ${_rupiah(request.refundAmount)}',
                ),
              ),
            if (request.bankName?.isNotEmpty == true && request.totalPaid > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Rekening refund: ${request.bankName} / ${request.accountNumber} / ${request.accountName}',
                ),
              ),
            if (request.adminNote?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Catatan Admin: ${request.adminNote}'),
              ),
            if (waiting && request.pendingPaymentCount > 0)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Verifikasi pembayaran yang masih pending dahulu.',
                  style: TextStyle(color: AppTheme.warning),
                ),
              ),
            if (waiting) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => _process(request, 'tolak'),
                    child: const Text('Tolak'),
                  ),
                  FilledButton(
                    onPressed: request.pendingPaymentCount > 0
                        ? null
                        : () => _process(request, 'setujui'),
                    child: const Text('Setujui'),
                  ),
                ],
              ),
            ] else if (refundWaiting) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _completeRefund(request),
                icon: const Icon(Icons.account_balance_outlined),
                label: const Text('Tandai refund selesai'),
              ),
            ] else if (request.refundStatus == 'dikembalikan') ...[
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Refund ${_rupiah(request.refundAmount)} telah dikirim · ${request.refundReference ?? '-'}',
                  style: const TextStyle(color: AppTheme.success),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _rupiah(double amount) {
    final digits = amount.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp $grouped';
  }

  String _errorText(Object error) =>
      error.toString().replaceFirst('Exception: ', '');
}
