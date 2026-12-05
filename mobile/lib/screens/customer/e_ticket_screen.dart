import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/booking.dart';
import '../../widgets/booking_widgets.dart';
import 'booking_detail_screen.dart';

/// E-tiket setelah pembayaran lunas. Semua data berasal dari backend.
class ETicketScreen extends StatelessWidget {
  const ETicketScreen({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('E-Tiket')),
        body: Column(children: [
          const StepIndicator(current: 3),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const Icon(Icons.check_circle, size: 64, color: Colors.green),
              const SizedBox(height: 8),
              const Text('Pembayaran berhasil',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Pesanan disetujui. Tunjukkan e-tiket ini saat mengambil motor.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 20),
              TicketCard(booking: booking),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Kembali ke Beranda'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(bookingCode: booking.bookingCode),
                  ),
                ),
                child: const Text('Lihat detail pesanan'),
              ),
            ]),
          ),
        ]),
      );
}
