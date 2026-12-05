import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_exception.dart';
import '../core/constants.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);
  final AuthService _service;

  User? user;
  bool isLoading = false;
  bool isInitialized = false;

  bool get isLoggedIn => user != null;

  /// Dipanggil saat app dibuka: pulihkan sesi dari SharedPreferences.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.tokenKey);
    final userJson = prefs.getString(AppConstants.userKey);
    if (token != null && userJson != null) {
      user = User.fromJson(jsonDecode(userJson));
    }
    isInitialized = true;
    notifyListeners();
    if (user != null && !user!.isAdmin) await refresh();
  }

  /// Ambil data akun terbaru dari server. Gagal (misal offline) berarti data lama dipakai.
  Future<void> refresh() async {
    final current = user;
    if (current == null) return;
    try {
      final latest = User.fromJson(await _service.me());
      if (user?.email == latest.email) await updateUser(latest);
    } on ApiException {
      return;
    }
  }

  Future<void> updateUser(User latest) async {
    if (user == null) return; // sudah logout
    user = latest;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.userKey, jsonEncode(latest.toJson()));
    notifyListeners();
  }

  /// Return null jika sukses, atau pesan error.
  Future<String?> login(String email, String password) =>
      _authenticate(() => _service.login(email, password));

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? address,
  }) =>
      _authenticate(() => _service.register(
            name: name,
            email: email,
            password: password,
            phone: phone,
            address: address,
          ));

  Future<String?> _authenticate(Future<Map<String, dynamic>> Function() call) async {
    isLoading = true;
    notifyListeners();
    try {
      final data = await call();
      final loggedUser = User.fromJson(data['user']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.tokenKey, data['token']);
      await prefs.setString(AppConstants.userKey, jsonEncode(loggedUser.toJson()));
      user = loggedUser;
      return null;
    } on ApiException catch (e) {
      return e.detail;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _service.logout();
    } on ApiException {
      // Token mungkin sudah tidak valid; tetap hapus sesi lokal.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userKey);
    user = null;
    notifyListeners();
  }
}
