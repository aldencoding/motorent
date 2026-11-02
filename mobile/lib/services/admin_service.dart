import '../models/booking.dart';
import '../models/dashboard_stats.dart';
import '../models/user.dart';
import 'api_client.dart';

class AdminService {
  AdminService(this._api);
  final ApiClient _api;

  Future<DashboardStats> getDashboard() async =>
      DashboardStats.fromJson(await _api.get('/admin/dashboard'));

  Future<List<Booking>> getBookings() async {
    final data = await _api.get('/admin/bookings') as List;
    return data.map((e) => Booking.fromJson(e)).toList();
  }

  /// action: approve | reject | complete
  Future<Booking> changeBookingStatus(String bookingCode, String action) async =>
      Booking.fromJson(await _api.patch('/admin/bookings/$bookingCode/$action'));

  Future<List<User>> getCustomers() async {
    final data = await _api.get('/admin/customers') as List;
    return data.map((e) => User.fromJson(e)).toList();
  }
}
