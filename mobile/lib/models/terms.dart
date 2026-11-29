/// Syarat & Ketentuan sewa. Isinya berasal dari backend.
class Terms {
  Terms({required this.version, required this.sections});

  /// Dikirim saat memesan sebagai bukti versi yang disetujui.
  final String version;
  final List<TermsSection> sections;

  factory Terms.fromJson(Map<String, dynamic> json) => Terms(
        version: json['version'],
        sections: (json['sections'] as List)
            .map((e) => TermsSection(title: e['title'], body: e['body']))
            .toList(),
      );
}

class TermsSection {
  const TermsSection({required this.title, required this.body});
  final String title;
  final String body;
}
