import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_image.dart';
import '../../widgets/period_selector.dart';
import 'booking_summary_screen.dart';

class MotorcycleDetailScreen extends StatelessWidget {
  const MotorcycleDetailScreen({super.key, required this.plateNumber});
  final String plateNumber;

  @override
  Widget build(BuildContext context) {
    // Data diambil dari hasil pencarian, jadi ikut diperbarui saat tanggal diganti.
    final provider = context.watch<MotorcycleProvider>();
    final period = provider.period;
    final m = provider.motorcycles.where((m) => m.plateNumber == plateNumber).firstOrNull;

    if (m == null || period == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Motor')),
        body: provider.isLoading
            ? const LoadingView()
            : provider.error != null
                ? ErrorView(message: provider.error!, onRetry: provider.load)
                : const EmptyView('Motor tidak ditemukan.'),
      );
    }

    final checking = provider.isLoading || provider.error != null;

    return Scaffold(
      appBar: AppBar(title: Text(m.name)),
      body: ListView(children: [
        MotorcycleImage(url: m.imageUrl, height: 220),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(m.name,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              ),
              StatusChip(m.displayStatus),
            ]),
            const SizedBox(height: 4),
            Text('${formatRupiah(m.pricePerDay)} / hari',
                style: const TextStyle(
                    color: AppColors.action, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(children: [
              _spec(Icons.sell_outlined, 'Merek', m.brand),
              const SizedBox(width: 8),
              _spec(Icons.two_wheeler, 'Model', m.model),
              const SizedBox(width: 8),
              _spec(Icons.event_outlined, 'Tahun', '${m.year}'),
            ]),
            const SizedBox(height: 12),
            SectionCard(title: 'Tentang motor', children: [
              DetailRow('Kategori', m.category.label),
              DetailRow('Plat nomor', m.plateNumber),
              if ((m.description ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(m.description!),
              ],
            ]),
            const SizedBox(height: 12),
            SectionCard(title: 'Tanggal sewa', children: [
              PeriodSelector(
                period: period,
                onTap: () async {
                  final picked = await pickRentalPeriod(context, period);
                  if (picked != null) await provider.search(picked);
                },
              ),
              if (provider.error != null) ...[
                const SizedBox(height: 8),
                Text(provider.error!, style: const TextStyle(color: Colors.red)),
                TextButton(onPressed: provider.load, child: const Text('Coba lagi')),
              ] else if (!m.canBeRented && !provider.isLoading) ...[
                const SizedBox(height: 8),
                Text(
                  m.isBooked
                      ? 'Motor sudah dipesan pada tanggal ini. Coba tanggal lain.'
                      : 'Motor sedang tidak tersedia untuk disewa.',
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ]),
          ]),
        ),
      ]),
      bottomNavigationBar: PriceBar(
        label: 'Estimasi ${period.days} hari',
        price: period.estimate(m.pricePerDay),
        buttonText: m.canBeRented ? 'Pesan' : 'Tidak tersedia',
        loading: provider.isLoading,
        onPressed: (checking || !m.canBeRented)
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingSummaryScreen(motorcycle: m, period: period),
                  ),
                ),
      ),
    );
  }

  Widget _spec(IconData icon, String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
          ),
        ),
      );
}
