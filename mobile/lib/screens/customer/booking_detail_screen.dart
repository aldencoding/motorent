import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/formatters.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../services/booking_service.dart';
import '../../widgets/common_widgets.dart';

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
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(b.bookingCode, style: const TextStyle(fontWeight: FontWeight.w700)),
                          StatusChip(b.status),
                        ]),
                        const Divider(height: 24),
                        _row('Motor', b.motorcycle?.name ?? '-'),
                        _row('Plat nomor', b.motorcycle?.plateNumber ?? '-'),
                        _row('Tanggal mulai', formatDate(b.startDate)),
                        _row('Tanggal selesai', formatDate(b.endDate)),
                        _row('Durasi', '${b.duration} hari'),
                        _row('Harga / hari', formatRupiah(b.pricePerDay)),
                        const Divider(height: 24),
                        _row('Total', formatRupiah(b.totalPrice), bold: true),
                      ]),
                    ),
                  ),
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

  Widget _row(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ]),
      );
}
