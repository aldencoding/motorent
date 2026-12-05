import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/motorcycle_category.dart';
import '../../models/rental_period.dart';
import '../../providers/auth_provider.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/category_chips.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/period_selector.dart';
import '../../widgets/verification_widgets.dart';
import 'search_results_screen.dart';
import 'verification_screen.dart';

/// Beranda: pilih tanggal dulu, baru cari motor.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  RentalPeriod _period = RentalPeriod.startingFrom(DateTime.now());
  MotorcycleCategory? _category;

  Future<void> _changePeriod() async {
    final picked = await pickRentalPeriod(context, _period);
    if (picked != null && mounted) setState(() => _period = picked);
  }

  Future<void> _search() async {
    final provider = context.read<MotorcycleProvider>();
    // Jika app terbuka melewati tengah malam, tanggal lama tidak dipakai lagi.
    final period = _period.validFrom(DateTime.now());
    provider.search(period);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchResultsScreen(initialCategory: _category)),
    );
    // Tanggal bisa diubah di halaman hasil; samakan dengan beranda.
    if (mounted) setState(() => _period = provider.period ?? period);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = user?.name ?? '';

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Stack(children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: 60,
              child: GradientHeader(child: SizedBox.shrink()),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Halo, $name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70)),
                      const Text('Mau sewa motor kapan?',
                          style: TextStyle(
                              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        PeriodSelector(period: _period, onTap: _changePeriod),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CategoryChips(
                            selected: _category,
                            wrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            onSelected: (c) => setState(() => _category = c),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _search,
                          icon: const Icon(Icons.search),
                          label: const Text('Cari Motor'),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
          if (user != null && !user.isVerified)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: VerificationBanner(
                user: user,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const VerificationScreen()),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cara menyewa', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              SizedBox(height: 12),
              _HowTo(Icons.calendar_month_outlined, 'Pilih tanggal',
                  'Tentukan hari mulai dan selesai sewa.'),
              _HowTo(Icons.two_wheeler, 'Pilih motor',
                  'Bandingkan harga motor yang tersedia.'),
              _HowTo(Icons.confirmation_number_outlined, 'Bayar & dapatkan e-tiket',
                  'Pesanan langsung disetujui setelah pembayaran lunas.'),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _HowTo extends StatelessWidget {
  const _HowTo(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: 0.08),
              child: Icon(icon, color: AppColors.primary),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
        ),
      );
}
