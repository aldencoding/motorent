import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../providers/booking_provider.dart';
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

    Widget body;
    if (provider.isLoading && provider.bookings.isEmpty) {
      body = const LoadingView();
    } else if (provider.error != null) {
      body = ErrorView(message: provider.error!, onRetry: provider.load);
    } else if (provider.bookings.isEmpty) {
      body = const EmptyView('Belum ada riwayat booking.');
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: provider.bookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final b = provider.bookings[i];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingCode: b.bookingCode)),
                ),
                title: Text(b.motorcycle?.name ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('${b.bookingCode}\n${formatDate(b.startDate)} - ${formatDate(b.endDate)}\n'
                      '${formatRupiah(b.totalPrice)}'),
                ),
                isThreeLine: true,
                trailing: StatusChip(b.status),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('Riwayat Booking')), body: body);
  }
}
