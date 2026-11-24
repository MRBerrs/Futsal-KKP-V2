class Member {
  const Member({
    required this.id,
    required this.code,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.isActive = true,
  });

  final int id;
  final String code;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final bool isActive;

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: int.tryParse('${json['id']}') ?? 0,
      code: json['kode_member']?.toString() ?? '-',
      name: json['nama']?.toString() ?? '-',
      phone: json['no_telepon']?.toString() ?? '-',
      email: json['email']?.toString(),
      address: json['alamat']?.toString(),
      isActive: '${json['aktif']}' != '0',
    );
  }
}
