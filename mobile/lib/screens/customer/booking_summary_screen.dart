import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/motorcycle.dart';
import '../../models/rental_period.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_image.dart';
import '../../widgets/period_selector.dart';
import '../../widgets/terms_sheet.dart';
import 'payment_screen.dart';
import 'verification_screen.dart';

/// Pemeriksaan terakhir sebelum pesanan dikirim ke backend.
class BookingSummaryScreen extends StatefulWidget {
  const BookingSummaryScreen({super.key, required this.motorcycle, required this.period});
  final Motorcycle motorcycle;
  final RentalPeriod period;

  @override
  State<BookingSummaryScreen> createState() => _BookingSummaryScreenState();
}

class _BookingSummaryScreenState extends State<BookingSummaryScreen> {
  bool _submitting = false;

  /// Status dicek ulang ke server karena admin bisa mengubahnya kapan saja.
  Future<bool> _ensureVerified() async {
    final auth = context.read<AuthProvider>();
    setState(() => _submitting = true);
    await auth.refresh();
    if (!mounted) return false;
    setState(() => _submitting = false);
    if (auth.user?.isVerified ?? false) return true;

    final open = await confirmDialog(context, 'Akun belum terverifikasi',
        'Motor baru bisa disewa setelah dokumen identitas Anda disetujui admin. Lihat status verifikasi?');
    if (open && mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const VerificationScreen()));
    }
    return false;
  }

  Future<void> _submit() async {
    if (!await _ensureVerified() || !mounted) return;
    // Pesanan hanya dibuat setelah S&K disetujui.
    final termsVersion = await showTermsSheet(context);
    if (termsVersion == null || !mounted) return;

    setState(() => _submitting = true);
    final bookings = context.read<BookingProvider>();
    final motorcycles = context.read<MotorcycleProvider>();
    final error = await bookings.create(
      widget.motorcycle.plateNumber,
      toApiDate(widget.period.start),
      toApiDate(widget.period.end),
      termsVersion,
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _submitting = false);
      showSnack(context, error, error: true);
      motorcycles.load(); // ketersediaan mungkin sudah berubah
      return;
    }
    // Halaman pencarian dibuang agar tombol kembali tidak memesan dua kali.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => PaymentScreen(booking: bookings.lastCreated!)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final m = widget.motorcycle;
    final period = widget.period;
    final total = period.estimate(m.pricePerDay);

    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan Pesanan')),
      body: Column(children: [
        const StepIndicator(current: 1),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: MotorcycleImage(url: m.imageUrl, height: 64, width: 72),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      Text('${m.brand} • ${m.year} • ${m.plateNumber}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(title: 'Tanggal sewa', children: [PeriodSelector(period: period)]),
            const SizedBox(height: 12),
            SectionCard(title: 'Data penyewa', children: [
              DetailRow('Nama', user?.name ?? '-'),
              DetailRow('Email', user?.email ?? '-'),
              DetailRow('No. HP', user?.phone ?? '-'),
            ]),
            const SizedBox(height: 12),
            SectionCard(title: 'Rincian harga', children: [
              DetailRow('${formatRupiah(m.pricePerDay)} x ${period.days} hari', formatRupiah(total)),
              const Divider(height: 20, color: AppColors.border),
              DetailRow('Estimasi total', formatRupiah(total), emphasized: true),
              const SizedBox(height: 4),
              const Text('Total resmi dihitung sistem saat pesanan dibuat.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ]),
        ),
      ]),
      bottomNavigationBar: PriceBar(
        label: 'Estimasi total',
        price: total,
        buttonText: 'Buat Pesanan',
        loading: _submitting,
        onPressed: _submit,
      ),
    );
  }
}
