import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/booking.dart';
import '../../widgets/booking_widgets.dart';
import 'booking_detail_screen.dart';

/// Bukti pemesanan. Durasi dan total yang tampil berasal dari backend.
class ETicketScreen extends StatelessWidget {
  const ETicketScreen({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('E-Tiket')),
        body: Column(children: [
          const StepIndicator(current: 2),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const Icon(Icons.check_circle, size: 64, color: Colors.green),
              const SizedBox(height: 8),
              const Text('Pesanan berhasil dibuat',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Menunggu persetujuan admin. Pantau statusnya di menu Pesanan.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 20),
              TicketCard(booking: booking),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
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
