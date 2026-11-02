import '../models/booking.dart';
import 'api_client.dart';

class BookingService {
  BookingService(this._api);
  final ApiClient _api;

  /// Hanya mengirim motor & tanggal. Harga dan durasi dihitung backend.
  Future<Booking> create(String plateNumber, String startDate, String endDate) async {
    final data = await _api.post('/bookings', body: {
      'plate_number': plateNumber,
      'start_date': startDate,
      'end_date': endDate,
    });
    return Booking.fromJson(data);
  }

  Future<List<Booking>> getMine() async {
    final data = await _api.get('/bookings/my') as List;
    return data.map((e) => Booking.fromJson(e)).toList();
  }

  Future<Booking> getById(String bookingCode) async => Booking.fromJson(await _api.get('/bookings/$bookingCode'));

  Future<Booking> cancel(String bookingCode) async => Booking.fromJson(await _api.patch('/bookings/$bookingCode/cancel'));
}
