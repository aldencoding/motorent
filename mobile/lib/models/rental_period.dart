/// Periode sewa yang dipilih customer. Tanggal selesai ikut dihitung sebagai hari sewa,
/// sama dengan aturan backend.
class RentalPeriod {
  RentalPeriod(DateTime start, DateTime end)
      : start = DateTime(start.year, start.month, start.day),
        end = DateTime(end.year, end.month, end.day);

  /// Default pencarian: hari ini sampai besok.
  factory RentalPeriod.startingFrom(DateTime today) =>
      RentalPeriod(today, DateTime(today.year, today.month, today.day + 1));

  final DateTime start;
  final DateTime end;

  // Dihitung di UTC agar tidak terpengaruh pergeseran jam (DST).
  int get days =>
      DateTime.utc(end.year, end.month, end.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays +
      1;

  /// Hanya perkiraan untuk tampilan; total resmi selalu dihitung backend.
  double estimate(double pricePerDay) => pricePerDay * days;

  /// Periode ini jika masih berlaku, atau default jika tanggal mulainya sudah lewat.
  RentalPeriod validFrom(DateTime today) =>
      start.isBefore(DateTime(today.year, today.month, today.day))
          ? RentalPeriod.startingFrom(today)
          : this;

  @override
  bool operator ==(Object other) =>
      other is RentalPeriod && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}
