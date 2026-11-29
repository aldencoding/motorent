import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'booking_detail_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<BookingProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();

    Widget tab(List<Booking> bookings, String emptyMessage) {
      if (provider.isLoading && provider.bookings.isEmpty) return const LoadingView();
      if (provider.error != null) {
        return ErrorView(message: provider.error!, onRetry: provider.load);
      }
      return RefreshIndicator(
        onRefresh: provider.load,
        child: bookings.isEmpty
            // Tetap bisa ditarik untuk memuat ulang walau kosong.
            ? ListView(children: [const SizedBox(height: 80), EmptyView(emptyMessage)])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: bookings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => TicketCard(
                  booking: bookings[i],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingDetailScreen(bookingCode: bookings[i].bookingCode),
                    ),
                  ),
                ),
              ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pesanan Saya'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppColors.accent,
            indicatorWeight: 3,
            tabs: [Tab(text: 'Aktif'), Tab(text: 'Riwayat')],
          ),
        ),
        body: TabBarView(children: [
          tab(provider.bookings.where((b) => b.isOngoing).toList(), 'Belum ada pesanan aktif.'),
          tab(provider.bookings.where((b) => !b.isOngoing).toList(), 'Belum ada riwayat pesanan.'),
        ]),
      ),
    );
  }
}
