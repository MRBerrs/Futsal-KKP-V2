class User {
  const User({
    required this.id,
    required this.username,
    required this.name,
    required this.role,
    this.phone,
    this.email,
  });

  final int id;
  final String username;
  final String name;
  final String role;
  final String? phone;
  final String? email;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.tryParse('${json['id']}') ?? 0,
      username: json['username']?.toString() ?? '',
      name: json['nama']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      phone: json['no_telepon']?.toString(),
      email: json['email']?.toString(),
    );
  }
}
