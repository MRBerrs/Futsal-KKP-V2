import '../models/payment.dart';
import '../services/api_client.dart';

class PaymentRepository {
  PaymentRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Payment>> getPayments() async {
    final response = await _client.request('pembayaran.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Payment.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> submitCustomerPayment({
    required int bookingId,
    required double amount,
    required String method,
    String? filePath,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    await _client.upload(
      'customer_payment.php',
      fields: {
        'booking_id': bookingId.toString(),
        'jumlah': amount.toString(),
        'metode': method,
      },
      filePath: filePath,
      fileBytes: fileBytes,
      fileName: fileName,
    );
  }

  Future<void> verifyPayment({
    required int paymentId,
    required String status,
    String note = '',
  }) async {
    await _client.request('verifikasi_pembayaran.php', method: 'PUT', body: {
      'pembayaran_id': paymentId,
      'status_verifikasi': status,
      'catatan_admin': note,
    });
  }
}
