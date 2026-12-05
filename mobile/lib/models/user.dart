class User {
  final String name;
  final String email;
  final String? phone;
  final String? address;
  final String role;
  final int? bookingsCount;

  /// incomplete | unverified | pending | verified | rejected (hanya relevan untuk customer)
  final String verificationStatus;

  /// Alasan penolakan dari admin.
  final String? verificationNote;

  User({
    required this.name,
    required this.email,
    this.phone,
    this.address,
    required this.role,
    this.bookingsCount,
    this.verificationStatus = 'unverified',
    this.verificationNote,
  });

  bool get isAdmin => role == 'admin';

  bool get isVerified => verificationStatus == 'verified';

  /// Pendaftar baru harus mengirim dokumen sebelum masuk aplikasi.
  bool get mustCompleteDocuments => !isAdmin && verificationStatus == 'incomplete';

  /// Dokumen hanya boleh diunggah/diganti selama belum diperiksa atau disetujui.
  bool get canEditDocuments => verificationStatus != 'pending' && !isVerified;

  factory User.fromJson(Map<String, dynamic> json) => User(
        name: json['name'],
        email: json['email'],
        phone: json['phone'],
        address: json['address'],
        role: json['role'] ?? 'customer',
        bookingsCount: json['bookings_count'],
        verificationStatus: json['verification_status'] ?? 'unverified',
        verificationNote: json['verification_note'],
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'role': role,
        'verification_status': verificationStatus,
        'verification_note': verificationNote,
      };
}
