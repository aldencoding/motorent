import 'booking.dart';
import 'motorcycle_category.dart';

/// Ringkasan dashboard admin. Semua angka dihitung backend (zona waktu WIB).
class DashboardStats {
  DashboardStats({
    required this.today,
    required this.totalMotorcycles,
    required this.unpaidBookings,
    required this.pendingBookings,
    required this.action,
    required this.revenue,
    required this.fleet,
    required this.categories,
    required this.topMotorcycles,
    required this.recentBookings,
  });

  final DateTime today;
  final int totalMotorcycles;
  final int unpaidBookings;

  /// Booking lama (sebelum ada pembayaran) yang menunggu keputusan admin.
  final int pendingBookings;
  final ActionCounts action;
  final Revenue revenue;
  final Fleet fleet;
  final List<CategoryStat> categories;
  final List<TopMotorcycle> topMotorcycles;
  final List<Booking> recentBookings;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) =>
        (json[key] as List).map((e) => parse(Map<String, dynamic>.from(e))).toList();

    return DashboardStats(
      today: DateTime.parse(json['today']),
      totalMotorcycles: json['total_motorcycles'],
      unpaidBookings: json['unpaid_bookings'],
      pendingBookings: json['pending_bookings'],
      action: ActionCounts.fromJson(json['action']),
      revenue: Revenue.fromJson(json['revenue']),
      fleet: Fleet.fromJson(json['fleet']),
      categories: list('categories', CategoryStat.fromJson),
      topMotorcycles: list('top_motorcycles', TopMotorcycle.fromJson),
      recentBookings: list('recent_bookings', Booking.fromJson),
    );
  }
}

class ActionCounts {
  ActionCounts.fromJson(Map<String, dynamic> json)
      : overdueReturns = json['overdue_returns'],
        pickupsToday = json['pickups_today'],
        returnsToday = json['returns_today'],
        needsRefund = json['needs_refund'],
        pendingVerifications = json['pending_verifications'] ?? 0;
  final int overdueReturns;
  final int pickupsToday;
  final int returnsToday;
  final int needsRefund;
  final int pendingVerifications;
}

class Revenue {
  Revenue.fromJson(Map<String, dynamic> json)
      : today = json['today'],
        thisMonth = json['this_month'],
        lastMonth = json['last_month'],
        lastSevenDays = (json['last_7_days'] as List)
            .map((e) => DailyRevenue(DateTime.parse(e['date']), e['total']))
            .toList();
  final int today;
  final int thisMonth;
  final int lastMonth;
  final List<DailyRevenue> lastSevenDays;

  /// Perubahan terhadap bulan lalu dalam persen; null jika bulan lalu nol.
  int? get changePercent =>
      lastMonth == 0 ? null : ((thisMonth - lastMonth) * 100 / lastMonth).round();
}

class DailyRevenue {
  const DailyRevenue(this.date, this.total);
  final DateTime date;
  final int total;
}

class Fleet {
  Fleet.fromJson(Map<String, dynamic> json)
      : rented = json['rented'],
        ready = json['ready'],
        maintenance = json['maintenance'],
        unavailable = json['unavailable'],
        inactive = json['inactive'];
  final int rented;
  final int ready;
  final int maintenance;
  final int unavailable;
  final int inactive;
}

class CategoryStat {
  CategoryStat.fromJson(Map<String, dynamic> json)
      : category = MotorcycleCategory.fromApi(json['category']),
        total = json['total'],
        rented = json['rented'];
  final MotorcycleCategory category;
  final int total;
  final int rented;
}

class TopMotorcycle {
  TopMotorcycle.fromJson(Map<String, dynamic> json)
      : plateNumber = json['plate_number'],
        name = json['name'],
        bookings = json['bookings'],
        revenue = json['revenue'];
  final String plateNumber;
  final String name;
  final int bookings;
  final int revenue;
}
