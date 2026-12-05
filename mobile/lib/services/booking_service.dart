import '../models/booking.dart';
import 'api_client.dart';

class BookingService {
  BookingService(this._api);
  final ApiClient _api;

  /// Mengirim motor, tanggal & persetujuan S&K. Harga, durasi, dan waktu persetujuan diisi backend.
  /// Hanya dipanggil setelah penyewa menyetujui S&K versi [termsVersion].
  Future<Booking> create(
      String plateNumber, String startDate, String endDate, String termsVersion) async {
    final data = await _api.post('/bookings', body: {
      'plate_number': plateNumber,
      'start_date': startDate,
      'end_date': endDate,
      'terms_accepted': true,
      'terms_version': termsVersion,
    });
    return Booking.fromJson(data);
  }

  Future<List<Booking>> getMine() async {
    final data = await _api.get('/bookings/my') as List;
    return data.map((e) => Booking.fromJson(e)).toList();
  }

  Future<Booking> getById(String bookingCode) async => Booking.fromJson(await _api.get('/bookings/$bookingCode'));

  Future<Booking> cancel(String bookingCode) async => Booking.fromJson(await _api.patch('/bookings/$bookingCode/cancel'));

  /// Tautan halaman bayar Midtrans (Snap) untuk booking yang belum dibayar.
  Future<String> pay(String bookingCode) async =>
      (await _api.post('/bookings/$bookingCode/pay'))['redirect_url'] as String;

  /// Minta backend mengecek status pembayaran ke Midtrans.
  Future<Booking> checkPayment(String bookingCode) async =>
      Booking.fromJson(await _api.post('/bookings/$bookingCode/payment/check'));
}
