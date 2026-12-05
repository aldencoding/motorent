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

  /// awaiting_payment | approved | completed | cancelled | expired | rejected
  /// (pending hanya untuk booking lama yang menunggu admin)
  final String status;
  final Motorcycle? motorcycle;
  final User? user;

  /// Null untuk booking yang dibuat sebelum persetujuan S&K diwajibkan.
  final DateTime? termsAcceptedAt;
  final String? termsVersion;

  /// Batas bayar untuk booking berstatus awaiting_payment.
  final DateTime? paymentExpiresAt;
  final Payment? payment;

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
    this.paymentExpiresAt,
    this.payment,
  });

  bool get canPay => status == 'awaiting_payment';

  bool get canCancel => status == 'pending' || canPay;

  /// Masih berjalan (tab "Aktif"); selain itu masuk riwayat.
  bool get isOngoing => canCancel || status == 'approved';

  /// Uang diterima tetapi pesanannya batal/kedaluwarsa/ditolak.
  bool get needsRefund =>
      payment?.status == 'paid' && const ['cancelled', 'expired', 'rejected'].contains(status);

  /// Contoh: 'Disetujui 29 Nov 2026, 20:15 (versi 1.0)'
  String? get termsSummary => termsAcceptedAt == null
      ? null
      : 'Disetujui ${formatDateTime(termsAcceptedAt!)} (versi $termsVersion)';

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
        termsAcceptedAt: _date(json['terms_accepted_at']),
        termsVersion: json['terms_version'],
        paymentExpiresAt: _date(json['payment_expires_at']),
        payment: json['payment'] != null ? Payment.fromJson(json['payment']) : null,
      );

  static DateTime? _date(dynamic value) => value == null ? null : DateTime.parse(value);
}

class Payment {
  const Payment({required this.status, this.type, this.paidAt});

  /// pending | paid | failed | expired | refunded
  final String status;

  /// Metode dari Midtrans, misal 'bank_transfer' atau 'qris'.
  final String? type;
  final DateTime? paidAt;

  String get summary {
    final method = (type ?? '').isEmpty ? '' : ' via ${type!.replaceAll('_', ' ')}';
    return switch (status) {
      'paid' => 'Lunas$method${paidAt == null ? '' : ', ${formatDateTime(paidAt!)}'}',
      'refunded' => 'Dana dikembalikan',
      'failed' => 'Pembayaran gagal',
      'expired' => 'Tidak dibayar',
      _ => 'Menunggu pembayaran',
    };
  }

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        status: json['status'],
        type: json['payment_type'],
        paidAt: Booking._date(json['paid_at']),
      );
}
