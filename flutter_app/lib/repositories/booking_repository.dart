import '../models/booking.dart';
import '../services/api_client.dart';

class BookingRepository {
  BookingRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<Booking>> getAllBookings() async {
    final response = await _client.request('booking.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Booking.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> updateStatus({required int bookingId, required String status}) async {
    await _client.request('booking.php', method: 'PUT', body: {
      'id': bookingId,
      'status': status,
    });
  }

  Future<List<Booking>> getMyBookings() async {
    final response = await _client.request('my_bookings.php');
    final data = response['data'] as List? ?? [];
    return data
        .map((item) => Booking.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> createCustomerBooking({
    required int fieldId,
    required int scheduleId,
    required String date,
    required double duration,
  }) {
    return _client.request('customer_booking.php', method: 'POST', body: {
      'lapangan_id': fieldId,
      'jadwal_id': scheduleId,
      'tanggal_main': date,
      'durasi_jam': duration,
    });
  }

  Future<void> cancelBooking(int bookingId, {String reason = 'Dibatalkan oleh customer'}) async {
    await _client.request('my_bookings.php', method: 'PUT', body: {
      'booking_id': bookingId,
      'alasan': reason,
    });
  }
}
