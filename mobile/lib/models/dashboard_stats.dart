class DashboardStats {
  final int totalMotorcycles;
  final int availableMotorcycles;
  final int pendingBookings;
  final int unpaidBookings;
  final int activeBookings;

  DashboardStats({
    required this.totalMotorcycles,
    required this.availableMotorcycles,
    required this.pendingBookings,
    required this.unpaidBookings,
    required this.activeBookings,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        totalMotorcycles: json['total_motorcycles'],
        availableMotorcycles: json['available_motorcycles'],
        pendingBookings: json['pending_bookings'],
        unpaidBookings: json['unpaid_bookings'] ?? 0,
        activeBookings: json['active_bookings'],
      );
}
