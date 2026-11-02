import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/booking.dart';
import '../models/dashboard_stats.dart';
import '../models/user.dart';
import '../services/admin_service.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider(this._service);
  final AdminService _service;

  DashboardStats? stats;
  List<Booking> bookings = [];
  List<User> customers = [];
  bool isLoading = false;
  String? error;

  Future<void> loadDashboard() => _run(() async => stats = await _service.getDashboard());
  Future<void> loadBookings() => _run(() async => bookings = await _service.getBookings());
  Future<void> loadCustomers() => _run(() async => customers = await _service.getCustomers());

  /// action: approve | reject | complete. Return null jika sukses, atau pesan error.
  Future<String?> changeBookingStatus(String bookingCode, String action) async {
    try {
      await _service.changeBookingStatus(bookingCode, action);
      bookings = await _service.getBookings();
      stats = await _service.getDashboard();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.detail;
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await job();
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    notifyListeners();
  }

  void clear() {
    stats = null;
    bookings = [];
    customers = [];
    error = null;
    notifyListeners();
  }
}
