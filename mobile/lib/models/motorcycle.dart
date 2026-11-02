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
  });

  bool get isAvailable => isActive && status == 'available';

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
      );
}
