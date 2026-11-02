import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/motorcycle.dart';
import '../../providers/booking_provider.dart';
import '../../services/motorcycle_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_image.dart';

class MotorcycleDetailScreen extends StatefulWidget {
  const MotorcycleDetailScreen({super.key, required this.plateNumber});
  final String plateNumber;

  @override
  State<MotorcycleDetailScreen> createState() => _MotorcycleDetailScreenState();
}

class _MotorcycleDetailScreenState extends State<MotorcycleDetailScreen> {
  Motorcycle? _motorcycle;
  String? _error;
  DateTime? _start;
  DateTime? _end;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final m = await context.read<MotorcycleService>().getById(widget.plateNumber);
      if (mounted) setState(() => _motorcycle = m);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = isStart ? today : (_start ?? today);
    final initial = isStart ? (_start ?? today) : (_end ?? first);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = null;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _book() async {
    if (_start == null || _end == null) {
      showSnack(context, 'Pilih tanggal mulai dan selesai terlebih dahulu.', error: true);
      return;
    }
    setState(() => _submitting = true);
    final error = await context
        .read<BookingProvider>()
        .create(_motorcycle!.plateNumber, toApiDate(_start!), toApiDate(_end!));
    if (!mounted) return;
    setState(() => _submitting = false);

    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    // Durasi & total harga berasal dari backend (lihat daftar booking terbaru).
    final booking = context.read<BookingProvider>().lastCreated!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Booking dibuat'),
        content: Text('Kode: ${booking.bookingCode}\n'
            'Durasi: ${booking.duration} hari\n'
            'Total: ${formatRupiah(booking.totalPrice)}\n\n'
            'Status: pending, menunggu persetujuan admin.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final m = _motorcycle;
    return Scaffold(
      appBar: AppBar(title: Text(m?.name ?? 'Detail Motor')),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : m == null
              ? const LoadingView()
              : ListView(children: [
                  MotorcycleImage(url: m.imageUrl, height: 200),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text(m.name,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                        ),
                        StatusChip(m.status),
                      ]),
                      const SizedBox(height: 4),
                      Text('${formatRupiah(m.pricePerDay)} / hari',
                          style: const TextStyle(
                              color: AppColors.accent, fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      _info('Merek', m.brand),
                      _info('Model', m.model),
                      _info('Tahun', '${m.year}'),
                      _info('Plat nomor', m.plateNumber),
                      if ((m.description ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(m.description!),
                      ],
                      const Divider(height: 32),
                      const Text('Pilih tanggal rental',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: _dateButton('Mulai', _start, () => _pickDate(isStart: true))),
                        const SizedBox(width: 12),
                        Expanded(child: _dateButton('Selesai', _end, () => _pickDate(isStart: false))),
                      ]),
                      const SizedBox(height: 8),
                      const Text('Durasi dan total harga dihitung otomatis oleh sistem saat booking.',
                          style: TextStyle(color: Colors.black54, fontSize: 12)),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: (!m.isAvailable || _submitting) ? null : _book,
                        child: _submitting
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(m.isAvailable ? 'Booking Sekarang' : 'Motor tidak tersedia'),
                      ),
                    ]),
                  ),
                ]),
    );
  }

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Colors.black54))),
          Text(value),
        ]),
      );

  Widget _dateButton(String label, DateTime? value, VoidCallback onTap) => OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.calendar_today, size: 18),
        label: Text(value == null ? label : formatDate(toApiDate(value))),
      );
}
