class FieldUsage {
  const FieldUsage(
      {required this.name,
      required this.totalBooking,
      required this.totalHours});

  final String name;
  final int totalBooking;
  final double totalHours;

  factory FieldUsage.fromJson(Map<String, dynamic> json) {
    return FieldUsage(
      name: json['nama']?.toString() ?? '-',
      totalBooking: int.tryParse('${json['total_booking']}') ?? 0,
      totalHours: double.tryParse('${json['total_jam']}') ?? 0,
    );
  }
}

class ReportSummary {
  const ReportSummary({
    required this.totalBooking,
    required this.bookingValue,
    required this.totalPayments,
    required this.paymentValue,
    required this.refundValue,
    required this.netRevenue,
    required this.fieldUsage,
  });

  final int totalBooking;
  final double bookingValue;
  final int totalPayments;
  final double paymentValue;
  final double refundValue;
  final double netRevenue;
  final List<FieldUsage> fieldUsage;

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    final booking = Map<String, dynamic>.from(json['booking'] as Map? ?? {});
    final payment = Map<String, dynamic>.from(json['pembayaran'] as Map? ?? {});
    final fields = (json['lapangan_paling_digunakan'] as List? ?? [])
        .map((item) =>
            FieldUsage.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    return ReportSummary(
      totalBooking: int.tryParse('${booking['total_booking']}') ?? 0,
      bookingValue: double.tryParse('${booking['nilai_booking']}') ?? 0,
      totalPayments: int.tryParse('${payment['total_transaksi']}') ?? 0,
      paymentValue: double.tryParse('${payment['total_pembayaran']}') ?? 0,
      refundValue: double.tryParse('${payment['total_pengembalian']}') ?? 0,
      netRevenue: double.tryParse('${payment['pendapatan_bersih']}') ??
          (double.tryParse('${payment['total_pembayaran']}') ?? 0),
      fieldUsage: fields,
    );
  }
}
