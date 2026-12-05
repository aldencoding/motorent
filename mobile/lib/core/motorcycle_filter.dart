import '../models/motorcycle.dart';
import '../models/motorcycle_category.dart';

enum MotorcycleSort {
  cheapest('Harga termurah'),
  priciest('Harga termahal');

  const MotorcycleSort(this.label);
  final String label;
}

/// Filter kategori & merek lalu urutkan. Motor yang bisa disewa selalu tampil lebih dulu.
List<Motorcycle> filterMotorcycles(
  List<Motorcycle> motorcycles, {
  MotorcycleCategory? category,
  String? brand,
  MotorcycleSort sort = MotorcycleSort.cheapest,
}) {
  final result = motorcycles
      .where((m) => (category == null || m.category == category) && (brand == null || m.brand == brand))
      .toList();
  result.sort((a, b) {
    if (a.canBeRented != b.canBeRented) return a.canBeRented ? -1 : 1;
    final byPrice = a.pricePerDay.compareTo(b.pricePerDay);
    return sort == MotorcycleSort.cheapest ? byPrice : -byPrice;
  });
  return result;
}
