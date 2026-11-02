import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/motorcycle.dart';
import '../services/motorcycle_service.dart';

class MotorcycleProvider extends ChangeNotifier {
  MotorcycleProvider(this._service);
  final MotorcycleService _service;

  List<Motorcycle> motorcycles = [];
  bool isLoading = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      motorcycles = await _service.getAll();
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    notifyListeners();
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
    motorcycles = [];
    error = null;
    notifyListeners();
  }
}
