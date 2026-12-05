import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/common_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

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
      body = RefreshIndicator(
        onRefresh: admin.loadDashboard,
        child: GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _StatCard('Total Motor', s.totalMotorcycles, Icons.two_wheeler, AppColors.primary),
            _StatCard('Motor Tersedia', s.availableMotorcycles, Icons.check_circle_outline, Colors.green),
            _StatCard('Menunggu Bayar', s.unpaidBookings, Icons.hourglass_empty, AppColors.accent),
            // Hanya ada jika masih ada booking lama yang menunggu keputusan admin.
            if (s.pendingBookings > 0)
              _StatCard('Perlu Persetujuan', s.pendingBookings, Icons.pending_actions, Colors.red),
            _StatCard('Booking Aktif', s.activeBookings, Icons.directions_bike, Colors.blue),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Admin'), actions: [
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

class _StatCard extends StatelessWidget {
  const _StatCard(this.label, this.value, this.icon, this.color);
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 36, color: color),
          const SizedBox(height: 8),
          Text('$value', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: color)),
          Text(label, style: const TextStyle(color: Colors.black54)),
        ]),
      );
}
