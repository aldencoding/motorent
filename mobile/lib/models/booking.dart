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
      );
}
