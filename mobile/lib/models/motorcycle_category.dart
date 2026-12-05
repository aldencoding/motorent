/// Kategori motor. Daftar yang sama ada di backend (Motorcycle::CATEGORIES).
enum MotorcycleCategory {
  matic('Matic'),
  bebek('Bebek'),
  sport('Sport'),
  adventure('Adventure'),
  moge('Moge');

  const MotorcycleCategory(this.label);
  final String label;

  /// Nilai tak dikenal atau kosong dianggap matic, sama dengan default database.
  static MotorcycleCategory fromApi(String? value) =>
      values.asNameMap()[value] ?? MotorcycleCategory.matic;
}
