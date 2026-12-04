class Booking {
  const Booking({
    required this.id,
    required this.code,
    required this.date,
    required this.status,
    this.memberName,
    this.fieldName,
    this.startTime,
    this.endTime,
    this.duration = 1,
    this.totalPrice = 0,
    this.totalPaid = 0,
    this.paymentStatus,
    this.paymentVerification,
    this.paymentNote,
    this.cancellationStatus,
    this.cancellationReason,
    this.cancellationNote,
    this.refundStatus,
    this.refundAmount = 0,
    this.hasPendingPayment = false,
  });

  final int id;
  final String code;
  final String date;
  final String status;
  final String? memberName;
  final String? fieldName;
  final String? startTime;
  final String? endTime;
  final double duration;
  final double totalPrice;
  final double totalPaid;
  final String? paymentStatus;
  final String? paymentVerification;
  final String? paymentNote;
  final String? cancellationStatus;
  final String? cancellationReason;
  final String? cancellationNote;
  final String? refundStatus;
  final double refundAmount;
  final bool hasPendingPayment;

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: int.tryParse('${json['id']}') ?? 0,
      code: json['kode_booking']?.toString() ?? '-',
      date: json['tanggal_main']?.toString() ?? '-',
      status: json['status']?.toString() ?? '-',
      memberName: json['nama_member']?.toString(),
      fieldName: json['nama_lapangan']?.toString(),
      startTime: json['jam_mulai']?.toString(),
      endTime: json['jam_selesai']?.toString(),
      duration: double.tryParse('${json['durasi_jam']}') ?? 1,
      totalPrice: double.tryParse('${json['total_harga']}') ?? 0,
      totalPaid: double.tryParse('${json['total_dibayar']}') ?? 0,
      paymentStatus: json['status_pembayaran']?.toString(),
      paymentVerification: json['status_verifikasi']?.toString(),
      paymentNote: json['catatan_pembayaran']?.toString(),
      cancellationStatus: json['status_pembatalan']?.toString(),
      cancellationReason: json['alasan_pembatalan']?.toString(),
      cancellationNote: json['catatan_admin_pembatalan']?.toString(),
      refundStatus: json['status_refund']?.toString(),
      refundAmount: double.tryParse('${json['jumlah_refund']}') ?? 0,
      hasPendingPayment: json['ada_pembayaran_pending'] == true ||
          json['ada_pembayaran_pending']?.toString() == '1',
    );
  }
}
