class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    this.bookingId,
    this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  final bool isRead;
  final int? bookingId;
  final String? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: int.tryParse('${json['id']}') ?? 0,
      title: json['judul']?.toString() ?? '-',
      message: json['pesan']?.toString() ?? '-',
      isRead: '${json['dibaca']}' == '1',
      bookingId: int.tryParse('${json['booking_id']}'),
      createdAt: json['created_at']?.toString(),
    );
  }
}
