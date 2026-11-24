import 'package:flutter/material.dart';

import '../../models/field.dart';
import '../../repositories/field_repository.dart';

class LapanganScreen extends StatefulWidget {
  const LapanganScreen({super.key});

  @override
  State<LapanganScreen> createState() => _LapanganScreenState();
}

class _LapanganScreenState extends State<LapanganScreen> {
  final _repository = FieldRepository();
  late Future<List<Field>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadFields();
  }

  Future<List<Field>> _loadFields() => _repository.getFields();

  void _reload() {
    setState(() {
      _future = _loadFields();
    });
  }

  Future<void> _addField() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final descriptionController = TextEditingController();
    final facilitiesController = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Tambah Lapangan'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
                child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama lapangan'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama wajib diisi'
                      : null,
                ),
                TextFormField(
                  controller: descriptionController,
                  decoration:
                      const InputDecoration(labelText: 'Deskripsi (opsional)'),
                  maxLines: 2,
                ),
                TextFormField(
                  controller: facilitiesController,
                  decoration:
                      const InputDecoration(labelText: 'Fasilitas (opsional)'),
                  maxLines: 2,
                ),
                TextFormField(
                  controller: priceController,
                  decoration: const InputDecoration(labelText: 'Harga per jam'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final price = double.tryParse(value ?? '');
                    return price == null || price <= 0
                        ? 'Harga harus valid'
                        : null;
                  },
                ),
              ],
            )),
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
                        await _repository.createField(
                          name: nameController.text.trim(),
                          price: double.parse(priceController.text),
                          description: descriptionController.text.trim(),
                          facilities: facilitiesController.text.trim(),
                        );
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
    nameController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    facilitiesController.dispose();
  }

  Future<void> _editField(Field field) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: field.name);
    final priceController =
        TextEditingController(text: field.pricePerHour.toString());
    final descriptionController =
        TextEditingController(text: field.description ?? '');
    final facilitiesController =
        TextEditingController(text: field.facilities ?? '');
    var status = field.status ?? 'aktif';
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Edit Lapangan'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama lapangan'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama wajib diisi'
                      : null),
              TextFormField(
                  controller: descriptionController,
                  decoration:
                      const InputDecoration(labelText: 'Deskripsi (opsional)'),
                  maxLines: 2),
              TextFormField(
                  controller: facilitiesController,
                  decoration:
                      const InputDecoration(labelText: 'Fasilitas (opsional)'),
                  maxLines: 2),
              TextFormField(
                  controller: priceController,
                  decoration: const InputDecoration(labelText: 'Harga per jam'),
                  keyboardType: TextInputType.number,
                  validator: (value) => double.tryParse(value ?? '') == null
                      ? 'Harga tidak valid'
                      : null),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                  DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif')),
                ],
                onChanged: (value) => setDialogState(() => status = value!),
              ),
            ])),
          ),
          actions: [
            TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Batal')),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _repository.updateField(
                          id: field.id,
                          name: nameController.text.trim(),
                          price: double.parse(priceController.text),
                          status: status,
                          description: descriptionController.text.trim(),
                          facilities: facilitiesController.text.trim(),
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _reload();
                      } catch (error) {
                        if (!mounted || !dialogContext.mounted) return;
                        setDialogState(() => saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(error
                                .toString()
                                .replaceFirst('Exception: ', ''))));
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    priceController.dispose();
    descriptionController.dispose();
    facilitiesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Lapangan'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addField,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Field>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Gagal memuat lapangan: ${snapshot.error}'));
          }
          final fields = snapshot.data ?? [];
          if (fields.isEmpty) {
            return const Center(child: Text('Belum ada data lapangan'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: fields.length,
            itemBuilder: (context, index) {
              final field = fields[index];
              final active = field.status == 'aktif';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(active ? Icons.sports_soccer : Icons.block),
                  ),
                  title: Text(field.name),
                  subtitle:
                      Text('Rp ${field.pricePerHour.toStringAsFixed(0)} / jam'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(label: Text(active ? 'Aktif' : 'Nonaktif')),
                      IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editField(field)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
