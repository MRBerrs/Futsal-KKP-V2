class TodaySchedule {
  const TodaySchedule({
    required this.fieldName,
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    this.bookingCode,
    this.bookingStatus,
  });

  final String fieldName;
  final String startTime;
  final String endTime;
  final bool isAvailable;
  final String? bookingCode;
  final String? bookingStatus;

  factory TodaySchedule.fromJson(Map<String, dynamic> json) {
    return TodaySchedule(
      fieldName: json['nama_lapangan']?.toString() ?? '-',
      startTime: json['jam_mulai']?.toString() ?? '-',
      endTime: json['jam_selesai']?.toString() ?? '-',
      isAvailable: json['status_jadwal']?.toString() == 'tersedia',
      bookingCode: json['kode_booking']?.toString(),
      bookingStatus: json['status_booking']?.toString(),
    );
  }
}
