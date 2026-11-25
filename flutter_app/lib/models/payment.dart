class Payment {
  const Payment({
    required this.id,
    required this.bookingCode,
    this.memberName,
    required this.amount,
    required this.method,
    required this.status,
    this.verificationStatus,
    this.proof,
    this.proofFormat,
    this.paidAt,
    this.createdAt,
    this.note,
  });

  final int id;
  final String bookingCode;
  final String? memberName;
  final double amount;
  final String method;
  final String status;
  final String? verificationStatus;
  final String? proof;
  final String? proofFormat;
  final String? paidAt;
  final String? createdAt;
  final String? note;

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: int.tryParse('${json['id']}') ?? 0,
      bookingCode: json['kode_booking']?.toString() ?? '-',
      memberName: json['nama_member']?.toString(),
      amount: double.tryParse('${json['jumlah']}') ?? 0,
      method: json['metode']?.toString() ?? '-',
      status: json['status']?.toString() ?? '-',
      verificationStatus: json['status_verifikasi']?.toString(),
      proof: json['bukti_pembayaran']?.toString(),
      proofFormat: json['format_bukti']?.toString().toLowerCase(),
      paidAt: json['dibayar_pada']?.toString(),
      createdAt: json['created_at']?.toString(),
      note: json['catatan_admin']?.toString(),
    );
  }
}
