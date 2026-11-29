import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';

class BookingProvider extends ChangeNotifier {
  BookingProvider(this._service);
  final BookingService _service;

  List<Booking> bookings = [];
  Booking? lastCreated; // booking terakhir yang dibuat (data dari backend)
  bool isLoading = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      bookings = await _service.getMine();
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    notifyListeners();
  }

  /// Return null jika sukses, atau pesan error.
  Future<String?> create(
      String plateNumber, String startDate, String endDate, String termsVersion) async {
    try {
      lastCreated = await _service.create(plateNumber, startDate, endDate, termsVersion);
      await load();
      return null;
    } on ApiException catch (e) {
      return e.detail;
    }
  }

  Future<String?> cancel(String bookingCode) async {
    try {
      await _service.cancel(bookingCode);
      await load();
      return null;
    } on ApiException catch (e) {
      return e.detail;
    }
  }

  void clear() {
    bookings = [];
    error = null;
    notifyListeners();
  }
}
