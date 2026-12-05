import 'user.dart';

/// Jenis dokumen identitas. Daftar yang sama ada di backend (UserDocument::TYPES).
enum DocumentType {
  ktp('Foto KTP', 'Seluruh tulisan harus terbaca'),
  selfie('Selfie dengan KTP', 'Wajah dan KTP terlihat jelas'),
  kk('Kartu Keluarga', 'Seluruh halaman depan terlihat'),
  npwp('NPWP', 'Opsional', isRequired: false);

  const DocumentType(this.label, this.hint, {this.isRequired = true});
  final String label;
  final String hint;
  final bool isRequired;
}

/// Status verifikasi seorang penyewa beserta dokumen yang sudah diunggah.
class Verification {
  const Verification({required this.user, required this.uploaded});
  final User user;
  final Set<DocumentType> uploaded;

  bool get isComplete =>
      DocumentType.values.where((t) => t.isRequired).every(uploaded.contains);

  factory Verification.fromJson(Map<String, dynamic> json) {
    final names = DocumentType.values.asNameMap();
    return Verification(
      user: User.fromJson(Map<String, dynamic>.from(json['user'])),
      uploaded: {
        for (final type in json['documents'] as List)
          if (names[type] != null) names[type]!,
      },
    );
  }
}
