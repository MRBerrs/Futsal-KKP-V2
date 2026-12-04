class BookingCancellation {
  const BookingCancellation({
    required this.id,
    required this.bookingId,
    required this.bookingCode,
    required this.memberName,
    required this.fieldName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.reason,
    required this.status,
    required this.adminNote,
    required this.pendingPaymentCount,
    required this.totalPaid,
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    required this.refundAmount,
    required this.refundStatus,
    required this.refundReference,
  });

  final int id;
  final int bookingId;
  final String bookingCode;
  final String memberName;
  final String fieldName;
  final String date;
  final String startTime;
  final String endTime;
  final String reason;
  final String status;
  final String? adminNote;
  final int pendingPaymentCount;
  final double totalPaid;
  final String? bankName;
  final String? accountName;
  final String? accountNumber;
  final double refundAmount;
  final String? refundStatus;
  final String? refundReference;

  factory BookingCancellation.fromJson(Map<String, dynamic> json) {
    return BookingCancellation(
      id: int.tryParse('${json['id']}') ?? 0,
      bookingId: int.tryParse('${json['booking_id']}') ?? 0,
      bookingCode: json['kode_booking']?.toString() ?? '-',
      memberName: json['nama_member']?.toString() ?? '-',
      fieldName: json['nama_lapangan']?.toString() ?? '-',
      date: json['tanggal_main']?.toString() ?? '-',
      startTime: json['jam_mulai']?.toString() ?? '-',
      endTime: json['jam_selesai']?.toString() ?? '-',
      reason: json['alasan']?.toString() ?? '-',
      status: json['status_pembatalan']?.toString() ?? 'pending',
      adminNote: json['catatan_admin']?.toString(),
      pendingPaymentCount: int.tryParse('${json['pembayaran_pending']}') ?? 0,
      totalPaid: double.tryParse('${json['total_dibayar']}') ?? 0,
      bankName: json['bank_tujuan']?.toString(),
      accountName: json['nama_pemilik_rekening']?.toString(),
      accountNumber: json['nomor_rekening']?.toString(),
      refundAmount: double.tryParse('${json['jumlah_refund']}') ?? 0,
      refundStatus: json['status_refund']?.toString(),
      refundReference: json['nomor_referensi']?.toString(),
    );
  }
}
