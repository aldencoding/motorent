import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_exception.dart';
import '../core/constants.dart';

/// Satu-satunya tempat HTTP request dibuat. Service memakai kelas ini.
class ApiClient {
  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConstants.tokenKey);
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }

  late final Dio _dio;

  /// Mengembalikan field `data` dari response sukses.
  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _dio.request(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return res.data['data'];
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      request('GET', path, query: query);
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      request('POST', path, body: body);
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      request('PUT', path, body: body);
  Future<dynamic> patch(String path) => request('PATCH', path);
  Future<dynamic> delete(String path) => request('DELETE', path);

  /// Unggah file (multipart). Return field `data` seperti request biasa.
  Future<dynamic> postForm(String path, FormData form) async {
    try {
      // Unggahan di jaringan lambat butuh waktu lebih lama dari permintaan biasa.
      final res = await _dio.post(path,
          data: form, options: Options(sendTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)));
      return res.data['data'];
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  /// Mengunduh file mentah (misal foto dokumen) dengan token login.
  Future<Uint8List> getBytes(String path) async {
    try {
      final res = await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
      return Uint8List.fromList(res.data!);
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  ApiException _toApiException(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final errors = data['errors'];
      return ApiException(
        data['message'].toString(),
        statusCode: e.response?.statusCode,
        errors: errors is Map ? Map<String, dynamic>.from(errors) : const {},
      );
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return ApiException('Tidak dapat terhubung ke server. Pastikan backend berjalan.');
    }
    return ApiException('Terjadi kesalahan jaringan.', statusCode: e.response?.statusCode);
  }
}
