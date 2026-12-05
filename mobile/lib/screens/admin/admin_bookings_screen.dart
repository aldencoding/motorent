import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/booking.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/common_widgets.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AdminProvider>().loadBookings());
  }

  Future<void> _act(Booking b, String action, String label) async {
    final ok = await confirmDialog(context, '$label booking?', b.bookingCode);
    if (!ok || !mounted) return;
    final error = await context.read<AdminProvider>().changeBookingStatus(b.bookingCode, action);
    if (!mounted) return;
    showSnack(context, error ?? 'Booking berhasil di-$label.', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    Widget body;
    if (admin.isLoading && admin.bookings.isEmpty) {
      body = const LoadingView();
    } else if (admin.error != null && admin.bookings.isEmpty) {
      body = ErrorView(message: admin.error!, onRetry: admin.loadBookings);
    } else if (admin.bookings.isEmpty) {
      body = const EmptyView('Belum ada booking.');
    } else {
      body = RefreshIndicator(
        onRefresh: admin.loadBookings,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: admin.bookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _BookingTile(booking: admin.bookings[i], onAction: _act),
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('Semua Booking')), body: body);
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.onAction});
  final Booking booking;
  final Future<void> Function(Booking, String, String) onAction;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(b.bookingCode, style: const TextStyle(fontWeight: FontWeight.w700)),
            StatusChip(b.status),
          ]),
          const SizedBox(height: 6),
          Text('${b.motorcycle?.name ?? '-'}  •  ${b.user?.name ?? '-'}'),
          Text('${formatDate(b.startDate)} - ${formatDate(b.endDate)} (${b.duration} hari)',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          Text(formatRupiah(b.totalPrice), style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('S&K: ${b.termsSummary ?? 'tidak tercatat'}',
              style: const TextStyle(color: Colors.black54, fontSize: 12)),
          if (b.payment != null || b.canPay)
            Text('Bayar: ${b.payment?.summary ?? 'Menunggu pembayaran'}',
                style: const TextStyle(color: Colors.black54, fontSize: 12)),
          if (b.needsRefund)
            const Text('Perlu refund manual (cek dashboard Midtrans).',
                style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600)),
          if (b.status == 'pending')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40), backgroundColor: Colors.green),
                    onPressed: () => onAction(b, 'approve', 'approve'),
                    child: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40), backgroundColor: Colors.red),
                    onPressed: () => onAction(b, 'reject', 'reject'),
                    child: const Text('Reject'),
                  ),
                ),
              ]),
            ),
          if (b.status == 'approved')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                onPressed: () => onAction(b, 'complete', 'complete'),
                child: const Text('Selesaikan (Complete)'),
              ),
            ),
        ]),
      ),
    );
  }
}
