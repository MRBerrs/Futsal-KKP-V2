import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_client.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.api});

  final ApiClient? api;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _api = widget.api ?? ApiClient();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _openController = TextEditingController();
  final _closeController = TextEditingController();
  final _cancellationController = TextEditingController();
  final _minimumDpController = TextEditingController();
  final _paymentInfoController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _openAllDay = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final response = await _api.request('settings.php');
      final settings = Map<String, dynamic>.from(response['data'] as Map);
      _nameController.text = settings['nama_usaha']?.toString() ?? '';
      _addressController.text = settings['alamat']?.toString() ?? '';
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('nama_usaha', _nameController.text.trim());
      await preferences.setString(
        'alamat_usaha',
        _addressController.text.trim(),
      );
      _openController.text = _safeTime(settings['jam_buka']);
      _closeController.text = _safeTime(settings['jam_tutup']);
      _openAllDay =
          _openController.text.isEmpty && _closeController.text.isEmpty;
      _cancellationController.text =
          settings['aturan_pembatalan']?.toString() ?? '';
      _minimumDpController.text = settings['minimal_dp']?.toString() ?? '50';
      _paymentInfoController.text =
          settings['info_pembayaran']?.toString() ?? '';
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _api.request(
        'settings.php',
        method: 'PUT',
        body: {
          'nama_usaha': _nameController.text.trim(),
          'alamat': _addressController.text.trim(),
          'jam_buka': _openAllDay ? null : _openController.text.trim(),
          'jam_tutup': _openAllDay ? null : _closeController.text.trim(),
          'aturan_pembatalan': _cancellationController.text.trim(),
          'info_pembayaran': _paymentInfoController.text.trim(),
          'minimal_dp': double.parse(_minimumDpController.text.trim()),
        },
      );
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('nama_usaha', _nameController.text.trim());
      await preferences.setString(
        'alamat_usaha',
        _addressController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan berhasil disimpan')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _openController.dispose();
    _closeController.dispose();
    _cancellationController.dispose();
    _minimumDpController.dispose();
    _paymentInfoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Operasional')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Nama usaha'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama usaha wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Alamat'),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Buka 24 Jam'),
                    subtitle: const Text('Jam buka dan tutup tidak dibatasi'),
                    value: _openAllDay,
                    onChanged: (value) => setState(() => _openAllDay = value),
                  ),
                  if (_openAllDay)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Lapangan tersedia sepanjang hari. Jam buka dan tutup dikirim sebagai NULL.',
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _openController,
                            keyboardType: TextInputType.datetime,
                            decoration: const InputDecoration(
                                labelText: 'Jam buka (HH:MM)'),
                            validator: _validateTime,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _closeController,
                            keyboardType: TextInputType.datetime,
                            decoration: const InputDecoration(
                                labelText: 'Jam tutup (HH:MM)'),
                            validator: _validateTime,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _minimumDpController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Minimal DP (%)',
                      suffixText: '%',
                    ),
                    validator: (value) {
                      final percent = double.tryParse(value?.trim() ?? '');
                      return percent == null || percent < 0 || percent > 100
                          ? 'Masukkan persentase 0 sampai 100'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _cancellationController,
                    minLines: 2,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(labelText: 'Aturan pembatalan'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _paymentInfoController,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Info pembayaran transfer / QRIS',
                      hintText:
                          'Contoh: nama bank, nomor rekening, nama pemilik, atau instruksi QRIS',
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const ValueKey('settings-save'),
                    onPressed: _saving ? null : _saveSettings,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Menyimpan...' : 'Simpan Pengaturan'),
                  ),
                ],
              ),
            ),
    );
  }

  String? _validateTime(String? value) {
    if (value == null ||
        !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value.trim())) {
      return 'Gunakan format HH:MM';
    }
    return null;
  }

  String _safeTime(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : '';
  }
}
