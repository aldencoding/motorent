import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/common_widgets.dart';
import 'dashboard_sections.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen(
      {super.key, required this.onOpenBookings, required this.onOpenCustomers});

  /// Pindah ke tab Booking.
  final VoidCallback onOpenBookings;

  /// Pindah ke tab Customer.
  final VoidCallback onOpenCustomers;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AdminProvider>().loadDashboard());
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final s = admin.stats;

    Widget body;
    if (s == null && admin.error != null) {
      body = ErrorView(message: admin.error!, onRetry: admin.loadDashboard);
    } else if (s == null) {
      body = const LoadingView();
    } else {
      final sections = <Widget>[
        Text('Ringkasan ${formatDayDate(s.today)}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
        ActionSection(
            stats: s,
            onOpenBookings: widget.onOpenBookings,
            onOpenCustomers: widget.onOpenCustomers),
        RevenueSection(revenue: s.revenue),
        FleetSection(stats: s),
        CategorySection(categories: s.categories),
        TopMotorcycleSection(motorcycles: s.topMotorcycles),
        RecentBookingSection(stats: s, onOpenBookings: widget.onOpenBookings),
      ];
      body = RefreshIndicator(
        onRefresh: admin.loadDashboard,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: sections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => sections[i],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Admin'), actions: [
        IconButton(
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
          onPressed: admin.loadDashboard,
        ),
        IconButton(
          tooltip: 'Logout',
          icon: const Icon(Icons.logout),
          onPressed: () async {
            if (await confirmDialog(context, 'Logout', 'Keluar dari akun admin?') && context.mounted) {
              await performLogout(context);
            }
          },
        ),
      ]),
      body: body,
    );
  }
}
