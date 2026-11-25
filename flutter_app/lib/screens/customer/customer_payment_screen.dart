import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/booking.dart';
import '../../repositories/payment_repository.dart';
import '../../services/api_client.dart';

class CustomerPaymentScreen extends StatefulWidget {
  const CustomerPaymentScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<CustomerPaymentScreen> createState() => _CustomerPaymentScreenState();
}

class _CustomerPaymentScreenState extends State<CustomerPaymentScreen> {
  final _repository = PaymentRepository();
  final _api = ApiClient();
  String _method = 'transfer';
  Uint8List? _proofBytes;
  String? _proofName;
  double? _minimumDpPercent;
  String? _paymentInfo;
  bool _payFullAmount = true;
  bool _pickingProof = false;

  @override
  void initState() {
    super.initState();
    _loadMinimumDp();
  }

  double get _remainingAmount =>
      (widget.booking.totalPrice - widget.booking.totalPaid)
          .clamp(0, widget.booking.totalPrice)
          .toDouble();

  double get _paymentAmount {
    if (_payFullAmount || _minimumDpPercent == null) return _remainingAmount;
    return widget.booking.totalPrice * _minimumDpPercent! / 100;
  }

  Future<void> _loadMinimumDp() async {
    try {
      final response = await _api.request('settings.php');
      final settings = Map<String, dynamic>.from(response['data'] as Map);
      final percentage =
          double.tryParse(settings['minimal_dp']?.toString() ?? '');
      if (mounted &&
          percentage != null &&
          percentage > 0 &&
          percentage <= 100) {
        setState(() => _minimumDpPercent = percentage);
      }
      final info = settings['info_pembayaran']?.toString().trim();
      if (mounted) setState(() => _paymentInfo = info);
    } catch (_) {
      // Keep the full payment option available if operational settings cannot load.
    }
  }

  String _rupiah(num value) {
    final digits = value.toStringAsFixed(0);
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }

  bool _saving = false;

  Future<void> _pickProof() async {
    if (_pickingProof || _saving) return;
    setState(() => _pickingProof = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) return;

      // ImagePicker menyimpan hasil sementara di cache Android. Baca saat
      // hasil picker masih tersedia; jangan simpan path untuk dibuka belakangan.
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        throw StateError('File bukti pembayaran kosong.');
      }
      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Ukuran bukti maksimal 5 MB. Pilih foto yang lebih kecil.'),
        ));
        return;
      }
      if (!mounted) return;
      setState(() {
        _proofBytes = bytes;
        _proofName = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Foto bukti tidak dapat dibaca. Silakan pilih ulang.'),
      ));
    } finally {
      if (mounted) setState(() => _pickingProof = false);
    }
  }

  Future<void> _submit() async {
    final amount = _paymentAmount;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jumlah pembayaran tidak valid')));
      return;
    }
    final proofBytes = _proofBytes;
    if (proofBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unggah bukti transfer atau QRIS')));
      return;
    }
    setState(() => _saving = true);
    try {
      await _repository.submitCustomerPayment(
        bookingId: widget.booking.id,
        amount: amount,
        method: _method,
        fileBytes: proofBytes,
        fileName: _proofName ?? 'bukti-pembayaran.jpg',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pembayaran dikirim untuk diverifikasi')));
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.booking.code,
              style: Theme.of(context).textTheme.titleLarge),
          Text('${widget.booking.fieldName ?? '-'} • ${widget.booking.date}'),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total tagihan'),
                  Text(_rupiah(widget.booking.totalPrice),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Tujuan pembayaran'),
              subtitle: Text(
                _paymentInfo?.isNotEmpty == true
                    ? _paymentInfo!
                    : 'Info transfer/QRIS belum diatur. Hubungi admin sebelum melakukan pembayaran.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cara membayar',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  const Text('1. Pilih jumlah yang akan dibayar.'),
                  const SizedBox(height: 6),
                  const Text('2. Selesaikan transfer atau pembayaran QRIS.'),
                  const SizedBox(height: 6),
                  const Text('3. Unggah bukti pembayaran di bawah.'),
                  const SizedBox(height: 10),
                  Text(
                    'Pembayaran dilakukan di luar aplikasi. Booking diproses setelah admin memeriksa bukti.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('1. Jumlah pembayaran',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: [
              if (_minimumDpPercent != null && widget.booking.totalPaid <= 0)
                ButtonSegment(
                  value: false,
                  label: Text(
                      'DP ${_minimumDpPercent!.toStringAsFixed(_minimumDpPercent!.truncateToDouble() == _minimumDpPercent ? 0 : 1)}%'),
                ),
              ButtonSegment(
                value: true,
                label: Text(widget.booking.totalPaid > 0
                    ? 'Bayar sisa'
                    : 'Bayar penuh'),
              ),
            ],
            selected: {_payFullAmount},
            onSelectionChanged: (values) =>
                setState(() => _payFullAmount = values.first),
          ),
          const SizedBox(height: 10),
          Text('Jumlah: ${_rupiah(_paymentAmount)}'),
          const SizedBox(height: 18),
          Text('2. Metode pembayaran',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'transfer',
                label: Text('Transfer'),
                icon: Icon(Icons.account_balance_outlined),
              ),
              ButtonSegment(
                value: 'qris',
                label: Text('QRIS'),
                icon: Icon(Icons.qr_code_2),
              ),
            ],
            selected: {_method},
            onSelectionChanged: (values) =>
                setState(() => _method = values.first),
          ),
          const SizedBox(height: 18),
          Text('3. Unggah bukti setelah membayar',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          OutlinedButton.icon(
              onPressed: _pickingProof || _saving ? null : _pickProof,
              icon: _pickingProof
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file),
              label: Text(_pickingProof
                  ? 'Memproses bukti...'
                  : _proofName ?? 'Upload bukti pembayaran')),
          if (_proofBytes != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 180,
              child: Image.memory(
                _proofBytes!,
                fit: BoxFit.contain,
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Mengirim...' : 'Kirim bukti pembayaran')),
        ],
      ),
    );
  }
}
