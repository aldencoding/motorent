class DashboardStats {
  final int totalMotorcycles;
  final int availableMotorcycles;
  final int pendingBookings;
  final int activeBookings;

  DashboardStats({
    required this.totalMotorcycles,
    required this.availableMotorcycles,
    required this.pendingBookings,
    required this.activeBookings,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        totalMotorcycles: json['total_motorcycles'],
        availableMotorcycles: json['available_motorcycles'],
        pendingBookings: json['pending_bookings'],
        activeBookings: json['active_bookings'],
      );
}
