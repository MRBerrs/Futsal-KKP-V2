import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/feedback_item.dart';
import '../../repositories/feedback_repository.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.role, this.repository});

  final String role;
  final FeedbackRepository? repository;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _categories = <String, String>{
    'bug': 'Bug',
    'saran': 'Saran',
    'keluhan': 'Keluhan',
    'lainnya': 'Lainnya',
  };

  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  late final FeedbackRepository _repository =
      widget.repository ?? FeedbackRepository();
  late Future<List<FeedbackItem>> _entriesFuture;
  String? _category;
  bool _saving = false;

  bool get _isAdmin => widget.role == 'admin';

  @override
  void initState() {
    super.initState();
    _entriesFuture = _loadEntries();
  }

  Future<List<FeedbackItem>> _loadEntries() =>
      _repository.getFeedback(mine: !_isAdmin);

  void _reloadEntries() {
    setState(() {
      _entriesFuture = _loadEntries();
    });
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _repository.submit(
        category: _category!,
        subject: _subjectController.text.trim(),
        message: _messageController.text.trim(),
      );
      if (!mounted) return;
      _subjectController.clear();
      _messageController.clear();
      _formKey.currentState?.reset();
      setState(() {
        _category = null;
        _entriesFuture = _loadEntries();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Masukan berhasil dikirim. Terima kasih!')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _respond(FeedbackItem item) async {
    final response = await showDialog<String>(
      context: context,
      builder: (_) => _FeedbackResponseDialog(item: item),
    );
    if (response == null) return;

    try {
      await _repository.respond(
        id: item.id,
        status: 'selesai',
        response: response,
      );
      if (!mounted) return;
      _reloadEntries();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggapan berhasil dikirim')),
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

  Color _statusColor(String status) {
    switch (status) {
      case 'selesai':
        return AppTheme.success;
      case 'diproses':
        return AppTheme.info;
      default:
        return AppTheme.warning;
    }
  }

  Widget _buildForm() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF315D3E), Color(0xFF1B3829)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: AppTheme.accentLime.withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.forum_outlined, size: 32, color: Colors.white),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Ceritakan pengalamanmu. Masukanmu membantu kami memperbaiki jR Futsal.',
                  style: TextStyle(color: Colors.white, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: const ValueKey('feedback-category'),
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: _categories.entries
                    .map((entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ))
                    .toList(),
                validator: (value) =>
                    value == null ? 'Kategori wajib dipilih' : null,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _category = value),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('feedback-subject'),
                controller: _subjectController,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Judul'),
                validator: (value) {
                  final length = value?.trim().length ?? 0;
                  if (length < 3) return 'Judul wajib diisi';
                  if (length > 100) return 'Judul maksimal 100 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 4),
              TextFormField(
                key: const ValueKey('feedback-message'),
                controller: _messageController,
                minLines: 5,
                maxLines: 8,
                maxLength: 1500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Detail masukan',
                  hintText:
                      'Jelaskan apa yang terjadi atau ide yang kamu punya',
                  alignLabelWithHint: true,
                ),
                validator: (value) => (value?.trim().length ?? 0) < 10
                    ? 'Ceritakan keluhan atau saran secara lengkap'
                    : null,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(_saving ? 'Mengirim...' : 'Kirim masukan'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEntries() {
    return FutureBuilder<List<FeedbackItem>>(
      future: _entriesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 44),
                  const SizedBox(height: 12),
                  const Text(
                    'Masukan belum bisa dimuat. Periksa koneksi atau coba lagi.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _reloadEntries,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        final entries = snapshot.data ?? const <FeedbackItem>[];
        if (entries.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(28),
            children: [
              const SizedBox(height: 80),
              Icon(Icons.forum_outlined,
                  size: 52,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 14),
              Text(
                _isAdmin
                    ? 'Belum ada masukan dari pengguna'
                    : 'Belum ada riwayat masukan',
                textAlign: TextAlign.center,
              ),
            ],
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reloadEntries(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final item = entries[index];
              final color = _statusColor(item.status);
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _isAdmin ? () => _respond(item) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _FeedbackBadge(
                              label: _categories[item.category] ?? 'Lainnya',
                              color: AppTheme.info,
                            ),
                            _FeedbackBadge(
                              label: item.status.toUpperCase(),
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_isAdmin) ...[
                          Text(item.senderName,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppTheme.textSecondary)),
                          const SizedBox(height: 3),
                        ],
                        Text(item.subject,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(item.message),
                        if (item.adminResponse?.isNotEmpty == true) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.success.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child:
                                Text('Tanggapan Admin: ${item.adminResponse}'),
                          ),
                        ],
                        if (item.createdAt?.isNotEmpty == true) ...[
                          const SizedBox(height: 10),
                          Text(item.createdAt!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppTheme.textSecondary)),
                        ],
                        if (_isAdmin && item.status != 'selesai') ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _respond(item),
                              icon: const Icon(Icons.reply_outlined),
                              label: const Text('Tanggapi'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _isAdmin
        ? const [Tab(text: 'Kirim masukan'), Tab(text: 'Masukan pengguna')]
        : const [Tab(text: 'Kirim masukan'), Tab(text: 'Riwayat saya')];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kritik & Saran'),
          actions: [
            IconButton(
              tooltip: 'Muat ulang masukan',
              onPressed: _reloadEntries,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: TabBar(isScrollable: true, tabs: tabs),
        ),
        body: TabBarView(
          children: [_buildForm(), _buildEntries()],
        ),
      ),
    );
  }
}

class _FeedbackBadge extends StatelessWidget {
  const _FeedbackBadge({required this.label, required this.color});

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

class _FeedbackResponseDialog extends StatefulWidget {
  const _FeedbackResponseDialog({required this.item});

  final FeedbackItem item;

  @override
  State<_FeedbackResponseDialog> createState() =>
      _FeedbackResponseDialogState();
}

class _FeedbackResponseDialogState extends State<_FeedbackResponseDialog> {
  late final TextEditingController _responseController =
      TextEditingController(text: widget.item.adminResponse ?? '');

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AlertDialog(
      title: const Text('Tanggapi masukan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.subject,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(item.message),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('feedback-admin-response'),
              controller: _responseController,
              minLines: 3,
              maxLines: 6,
              maxLength: 1500,
              decoration: const InputDecoration(
                labelText: 'Tanggapan Admin',
                hintText: 'Tulis tindak lanjut atau jawaban untuk pengguna',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_responseController.text.trim().isEmpty) return;
            Navigator.of(context).pop(_responseController.text.trim());
          },
          child: const Text('Simpan tanggapan'),
        ),
      ],
    );
  }
}
