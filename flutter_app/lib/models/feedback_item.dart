class FeedbackItem {
  const FeedbackItem({
    required this.id,
    required this.senderName,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    this.adminResponse,
    this.createdAt,
  });

  final int id;
  final String senderName;
  final String category;
  final String subject;
  final String message;
  final String status;
  final String? adminResponse;
  final String? createdAt;

  factory FeedbackItem.fromJson(Map<String, dynamic> json) {
    return FeedbackItem(
      id: int.tryParse('${json['id']}') ?? 0,
      senderName: json['nama_pengirim']?.toString() ?? 'Pengguna',
      category: json['kategori']?.toString() ?? 'lainnya',
      subject: json['judul']?.toString() ?? '-',
      message: json['pesan']?.toString() ?? '-',
      status: json['status']?.toString() ?? 'baru',
      adminResponse: json['tanggapan_admin']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}
