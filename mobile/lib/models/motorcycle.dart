import 'motorcycle_category.dart';

class Motorcycle {
  final String name;
  final String brand;
  final String model;
  final int year;
  final String plateNumber;
  final double pricePerDay;
  final String? description;
  final String? imageUrl;
  final String status; // available | unavailable | maintenance
  final bool isActive;

  Motorcycle({
    required this.name,
    required this.brand,
    required this.model,
    required this.year,
    required this.plateNumber,
    required this.pricePerDay,
    this.description,
    this.imageUrl,
    required this.status,
    required this.isActive,
    this.isBooked = false,
    this.category = MotorcycleCategory.matic,
  });

  final MotorcycleCategory category;

  /// Sudah ada booking approved pada tanggal yang dicari (hanya terisi saat mencari per tanggal).
  final bool isBooked;

  bool get isAvailable => isActive && status == 'available';

  bool get canBeRented => isAvailable && !isBooked;

  /// Status yang ditampilkan di UI.
  String get displayStatus {
    if (!isActive) return 'inactive';
    if (status == 'available' && isBooked) return 'booked';
    return status;
  }

  factory Motorcycle.fromJson(Map<String, dynamic> json) => Motorcycle(
        name: json['name'],
        brand: json['brand'],
        model: json['model'],
        year: json['year'],
        plateNumber: json['plate_number'],
        pricePerDay: double.parse(json['price_per_day'].toString()),
        description: json['description'],
        imageUrl: json['image_url'],
        status: json['status'],
        isActive: json['is_active'] == true || json['is_active'] == 1,
        isBooked: json['is_booked'] == true || json['is_booked'] == 1,
        category: MotorcycleCategory.fromApi(json['category']),
      );
}
