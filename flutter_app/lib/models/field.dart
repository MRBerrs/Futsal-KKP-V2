class Field {
  const Field({
    required this.id,
    required this.name,
    required this.pricePerHour,
    this.code,
    this.description,
    this.facilities,
    this.photo,
    this.status,
  });

  final int id;
  final String name;
  final double pricePerHour;
  final String? code;
  final String? description;
  final String? facilities;
  final String? photo;
  final String? status;

  factory Field.fromJson(Map<String, dynamic> json) {
    return Field(
      id: int.tryParse('${json['id']}') ?? 0,
      name: json['nama']?.toString() ?? '-',
      pricePerHour: double.tryParse('${json['harga_per_jam']}') ?? 0,
      code: json['kode']?.toString(),
      description: json['deskripsi']?.toString(),
      facilities: json['fasilitas']?.toString(),
      photo: json['foto']?.toString(),
      status: json['status']?.toString(),
    );
  }
}
