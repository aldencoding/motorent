import 'package:flutter_test/flutter_test.dart';
import 'package:motorent/core/formatters.dart';
import 'package:motorent/core/motorcycle_filter.dart';
import 'package:motorent/models/motorcycle.dart';
import 'package:motorent/models/rental_period.dart';

Motorcycle motor(String name, String brand, double price, {bool booked = false}) =>
    Motorcycle.fromJson({
      'name': name,
      'brand': brand,
      'model': name,
      'year': 2022,
      'plate_number': name,
      'price_per_day': price,
      'status': 'available',
      'is_active': true,
      'is_booked': booked,
    });

void main() {
  test('Durasi menghitung tanggal selesai, sama dengan backend', () {
    expect(RentalPeriod(DateTime(2026, 11, 5), DateTime(2026, 11, 5)).days, 1);
    expect(RentalPeriod(DateTime(2026, 11, 30), DateTime(2026, 12, 2)).days, 3);
    expect(RentalPeriod(DateTime(2026, 11, 5), DateTime(2026, 11, 7)).estimate(80000), 240000);
  });

  test('Periode yang sudah lewat diganti default', () {
    final old = RentalPeriod(DateTime(2026, 11, 5), DateTime(2026, 11, 9));
    expect(old.validFrom(DateTime(2026, 11, 5, 23)), old);
    expect(old.validFrom(DateTime(2026, 11, 6)),
        RentalPeriod(DateTime(2026, 11, 6), DateTime(2026, 11, 7)));
  });

  test('Motor yang sudah dipesan tidak bisa disewa', () {
    final m = motor('A', 'Honda', 1, booked: true);
    expect(m.canBeRented, isFalse);
    expect(m.displayStatus, 'booked');
  });

  test('Filter merek dan urutan; motor terpesan ditaruh di bawah', () {
    final list = [
      motor('murah-terpesan', 'Honda', 50, booked: true),
      motor('mahal', 'Honda', 150),
      motor('sedang', 'Honda', 100),
      motor('lain', 'Yamaha', 10),
    ];
    List<String> names(List<Motorcycle> items) => items.map((m) => m.name).toList();

    expect(names(filterMotorcycles(list, brand: 'Honda')), ['sedang', 'mahal', 'murah-terpesan']);
    expect(names(filterMotorcycles(list, sort: MotorcycleSort.priciest)),
        ['mahal', 'sedang', 'lain', 'murah-terpesan']);
  });

  test('Tanggal ditampilkan dalam bahasa Indonesia', () {
    expect(formatDayDate(DateTime(2026, 11, 29)), 'Min, 29 Nov 2026');
    expect(formatShortDate(DateTime(2026, 8, 1)), '1 Agu');
  });
}
