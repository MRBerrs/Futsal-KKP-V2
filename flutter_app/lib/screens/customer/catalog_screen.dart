import 'package:flutter/material.dart';

import '../../models/field.dart';
import '../../repositories/field_repository.dart';
import '../../services/api_client.dart';
import 'customer_booking_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _repository = FieldRepository();
  late Future<List<Field>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadFields();
  }

  Future<List<Field>> _loadFields() => _repository.getActiveFields();

  Widget _photoPlaceholder() => Container(
        height: 180,
        width: double.infinity,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_soccer, size: 52),
            SizedBox(height: 8),
            Text('Foto lapangan belum tersedia'),
          ],
        ),
      );

  Widget _fieldPhoto(Field field) {
    final photo = field.photo?.trim();
    if (photo == null || photo.isEmpty) return _photoPlaceholder();
    final imageUrl = photo.startsWith('http')
        ? photo
        : ApiClient.endpointUri(photo).toString();
    return Image.network(
      imageUrl,
      headers: ApiClient.headers(),
      height: 180,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _photoPlaceholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Lapangan')),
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
            return const Center(child: Text('Belum ada lapangan aktif'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: fields.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final field = fields[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldPhoto(field),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(field.name,
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 6),
                              Text(field.description ??
                                  'Lapangan futsal siap digunakan.'),
                              const SizedBox(height: 12),
                              Text('Fasilitas: ${field.facilities ?? '-'}'),
                              const SizedBox(height: 8),
                              Text(
                                  'Rp ${field.pricePerHour.toStringAsFixed(0)} / jam',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => CustomerBookingScreen(
                                            field: field)),
                                  ),
                                  icon: const Icon(Icons.event_available),
                                  label: const Text('Booking Sekarang'),
                                ),
                              ),
                            ],
                          ),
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
