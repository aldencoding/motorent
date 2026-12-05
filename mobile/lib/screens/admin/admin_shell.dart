import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import 'admin_bookings_screen.dart';
import 'admin_customers_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_motorcycles_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const _dashboardTab = 0;
  static const _bookingsTab = 2;
  static const _customersTab = 3;
  int _index = _dashboardTab;

  void _select(int index) {
    // Angka dashboard disegarkan setiap kali admin kembali ke tabnya.
    if (index == _dashboardTab && _index != _dashboardTab) {
      context.read<AdminProvider>().loadDashboard();
    }
    // Pengajuan verifikasi baru bisa masuk kapan saja.
    if (index == _customersTab && _index != _customersTab) {
      context.read<AdminProvider>().loadCustomers();
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: [
        AdminDashboardScreen(
          onOpenBookings: () => _select(_bookingsTab),
          onOpenCustomers: () => _select(_customersTab),
        ),
        const AdminMotorcyclesScreen(),
        const AdminBookingsScreen(),
        const AdminCustomersScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.two_wheeler_outlined), selectedIcon: Icon(Icons.two_wheeler), label: 'Motor'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Booking'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Customer'),
        ],
      ),
    );
  }
}
