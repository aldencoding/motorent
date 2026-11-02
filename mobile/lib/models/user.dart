class User {
  final String name;
  final String email;
  final String? phone;
  final String? address;
  final String role;
  final int? bookingsCount;

  User({
    required this.name,
    required this.email,
    this.phone,
    this.address,
    required this.role,
    this.bookingsCount,
  });

  bool get isAdmin => role == 'admin';

  factory User.fromJson(Map<String, dynamic> json) => User(
        name: json['name'],
        email: json['email'],
        phone: json['phone'],
        address: json['address'],
        role: json['role'] ?? 'customer',
        bookingsCount: json['bookings_count'],
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'role': role,
      };
}
