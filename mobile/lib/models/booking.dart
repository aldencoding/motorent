import '../core/formatters.dart';
import 'motorcycle.dart';
import 'user.dart';

class Booking {
  final String bookingCode;
  final String startDate;
  final String endDate;
  final int duration;
  final double pricePerDay;
  final double totalPrice;
  final String status; // pending | approved | rejected | cancelled | completed
  final Motorcycle? motorcycle;
  final User? user;

  /// Null untuk booking yang dibuat sebelum persetujuan S&K diwajibkan.
  final DateTime? termsAcceptedAt;
  final String? termsVersion;

  /// Contoh: 'Disetujui 29 Nov 2026, 20:15 (versi 1.0)'
  String? get termsSummary {
    final at = termsAcceptedAt?.toLocal();
    if (at == null) return null;
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Disetujui ${at.day} ${monthName(at.month)} ${at.year}, '
        '${two(at.hour)}:${two(at.minute)} (versi $termsVersion)';
  }

  Booking({
    required this.bookingCode,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.pricePerDay,
    required this.totalPrice,
    required this.status,
    this.motorcycle,
    this.user,
    this.termsAcceptedAt,
    this.termsVersion,
  });

  bool get canCancel => status == 'pending';

  /// Masih berjalan (tab "Aktif"); selain itu masuk riwayat.
  bool get isOngoing => status == 'pending' || status == 'approved';

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
        bookingCode: json['booking_code'],
        startDate: json['start_date'],
        endDate: json['end_date'],
        duration: json['duration'],
        pricePerDay: double.parse(json['price_per_day'].toString()),
        totalPrice: double.parse(json['total_price'].toString()),
        status: json['status'],
        motorcycle:
            json['motorcycle'] != null ? Motorcycle.fromJson(json['motorcycle']) : null,
        user: json['user'] != null ? User.fromJson(json['user']) : null,
        termsAcceptedAt: json['terms_accepted_at'] != null
            ? DateTime.parse(json['terms_accepted_at'])
            : null,
        termsVersion: json['terms_version'],
      );
}
