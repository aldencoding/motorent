/// Error yang sudah "dibersihkan" dari Dio, siap ditampilkan ke user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;

  ApiException(this.message, {this.statusCode, this.errors = const {}});

  /// Gabungkan pesan validasi field menjadi satu teks.
  String get detail {
    if (errors.isEmpty) return message;
    final lines = errors.values
        .expand((v) => v is List ? v : [v])
        .map((e) => e.toString());
    return lines.join('\n');
  }

  @override
  String toString() => message;
}
