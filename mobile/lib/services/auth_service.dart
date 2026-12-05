import 'api_client.dart';

class AuthService {
  AuthService(this._api);
  final ApiClient _api;

  /// Return map berisi 'user' dan 'token'.
  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _api.post('/auth/login', body: {'email': email, 'password': password});
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? address,
  }) async {
    final data = await _api.post('/auth/register', body: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (address != null && address.isNotEmpty) 'address': address,
    });
    return Map<String, dynamic>.from(data);
  }

  Future<void> logout() => _api.post('/auth/logout');

  /// Data akun terbaru (misal status verifikasi yang diubah admin).
  Future<Map<String, dynamic>> me() async =>
      Map<String, dynamic>.from(await _api.get('/auth/me'));
}
