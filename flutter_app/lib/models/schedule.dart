class Schedule {
  const Schedule({
    required this.id,
    required this.startTime,
    required this.endTime,
    this.isAvailable = true,
  });

  final int id;
  final String startTime;
  final String endTime;
  final bool isAvailable;

  factory Schedule.fromJson(Map<String, dynamic> json) {
    return Schedule(
      id: int.tryParse('${json['id']}') ?? 0,
      startTime: json['jam_mulai']?.toString() ?? '-',
      endTime: json['jam_selesai']?.toString() ?? '-',
      isAvailable: '${json['tersedia'] ?? 1}' != '0',
    );
  }
}
