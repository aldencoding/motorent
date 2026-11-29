import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/motorcycle.dart';
import '../models/rental_period.dart';
import '../services/motorcycle_service.dart';

class MotorcycleProvider extends ChangeNotifier {
  MotorcycleProvider(this._service);
  final MotorcycleService _service;

  List<Motorcycle> motorcycles = [];
  bool isLoading = false;
  String? error;

  /// Tanggal pencarian customer. Null untuk admin (daftar semua motor).
  RentalPeriod? period;

  // Hanya respons dari request terbaru yang dipakai (tanggal bisa diganti saat masih memuat).
  int _request = 0;

  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.getAll(period: period);
      if (request != _request) return;
      motorcycles = result;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    isLoading = false;
    notifyListeners();
  }

  /// Ganti tanggal sewa lalu muat ulang ketersediaan.
  Future<void> search(RentalPeriod newPeriod) {
    period = newPeriod;
    return load();
  }

  // --- admin: return null jika sukses, atau pesan error ---
  Future<String?> save(Map<String, dynamic> body, {String? plateNumber}) async {
    try {
      plateNumber == null
          ? await _service.create(body)
          : await _service.update(plateNumber, body);
      await load();
      return null;
    } on ApiException catch (e) {
      return e.detail;
    }
  }

  Future<String?> remove(String plateNumber) async {
    try {
      await _service.delete(plateNumber);
      await load();
      return null;
    } on ApiException catch (e) {
      return e.detail;
    }
  }

  void clear() {
    _request++; // abaikan respons yang masih berjalan
    motorcycles = [];
    period = null;
    isLoading = false;
    error = null;
    notifyListeners();
  }
}
