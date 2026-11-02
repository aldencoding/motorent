class AppConstants {
  /// Android emulator: 10.0.2.2 = localhost komputer.
  /// HP fisik: jalankan dengan --dart-define=API_BASE_URL=http://IP_KOMPUTER:8000/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static const String tokenKey = 'auth_token';
  static const String userKey = 'auth_user';
}
