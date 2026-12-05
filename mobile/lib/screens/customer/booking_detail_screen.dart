import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/formatters.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../services/booking_service.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'payment_screen.dart';

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.bookingCode});
  final String bookingCode;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  Booking? _booking;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final b = await context.read<BookingService>().getById(widget.bookingCode);
      if (mounted) setState(() => _booking = b);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _cancel() async {
    final ok = await confirmDialog(context, 'Batalkan booking?', 'Booking yang dibatalkan tidak dapat dikembalikan.');
    if (!ok || !mounted) return;
    final error = await context.read<BookingProvider>().cancel(widget.bookingCode);
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      showSnack(context, 'Booking dibatalkan.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : b == null
              ? const LoadingView()
              : ListView(padding: const EdgeInsets.all(16), children: [
                  TicketCard(booking: b),
                  const SizedBox(height: 12),
                  SectionCard(title: 'Rincian harga', children: [
                    DetailRow('Harga / hari', formatRupiah(b.pricePerDay)),
                    DetailRow('Durasi', '${b.duration} hari'),
                    DetailRow('Total', formatRupiah(b.totalPrice), emphasized: true),
                  ]),
                  if (b.payment != null) ...[
                    const SizedBox(height: 12),
                    SectionCard(title: 'Pembayaran', children: [
                      Text(b.payment!.summary),
                      if (b.needsRefund)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('Hubungi admin untuk pengembalian dana.',
                              style: TextStyle(color: Colors.red)),
                        ),
                    ]),
                  ],
                  if (b.termsSummary != null) ...[
                    const SizedBox(height: 12),
                    SectionCard(title: 'Syarat & Ketentuan', children: [Text(b.termsSummary!)]),
                  ],
                  if (b.canPay) ...[
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PaymentScreen(booking: b)),
                        );
                        if (mounted) _load();
                      },
                      child: const Text('Bayar Sekarang'),
                    ),
                  ],
                  if (b.canCancel) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red, minimumSize: const Size.fromHeight(48)),
                      onPressed: _cancel,
                      child: const Text('Batalkan Booking'),
                    ),
                  ],
                ]),
    );
  }
}
