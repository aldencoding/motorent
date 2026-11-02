import 'package:flutter_test/flutter_test.dart';
import 'package:motorent/models/booking.dart';
import 'package:motorent/models/motorcycle.dart';

void main() {
  test('Motorcycle.fromJson mem-parse harga desimal dari API', () {
    final m = Motorcycle.fromJson({
      'name': 'Honda Beat',
      'brand': 'Honda',
      'model': 'Beat',
      'year': 2022,
      'plate_number': 'B 1 X',
      'price_per_day': '80000.00',
      'status': 'available',
      'is_active': true,
    });
    expect(m.pricePerDay, 80000);
    expect(m.isAvailable, isTrue);
  });

  test('Booking hanya bisa cancel jika pending', () {
    Booking make(String status) => Booking.fromJson({
          'booking_code': 'MR-1',
          'start_date': '2026-11-05',
          'end_date': '2026-11-07',
          'duration': 3,
          'price_per_day': '80000.00',
          'total_price': '240000.00',
          'status': status,
        });
    expect(make('pending').canCancel, isTrue);
    expect(make('approved').canCancel, isFalse);
    expect(make('pending').totalPrice, 240000);
  });
}

