import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/motorcycle_filter.dart';
import '../../models/motorcycle_category.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/category_chips.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_card.dart';
import '../../widgets/period_selector.dart';
import 'motorcycle_detail_screen.dart';

/// Daftar motor untuk tanggal yang dipilih, dengan filter kategori, merek, dan urutan harga.
class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key, this.initialCategory});
  final MotorcycleCategory? initialCategory;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late MotorcycleCategory? _category = widget.initialCategory;
  String? _brand;
  MotorcycleSort _sort = MotorcycleSort.cheapest;

  Future<void> _changePeriod() async {
    final provider = context.read<MotorcycleProvider>();
    final picked = await pickRentalPeriod(context, provider.period!);
    if (picked != null) await provider.search(picked);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MotorcycleProvider>();
    final period = provider.period;
    if (period == null) return const Scaffold(); // sedang logout

    // Pilihan merek mengikuti kategori yang sedang dipilih.
    final brands = filterMotorcycles(provider.motorcycles, category: _category)
        .map((m) => m.brand)
        .toSet()
        .toList()
      ..sort();
    final brand = brands.contains(_brand) ? _brand : null;
    final motorcycles =
        filterMotorcycles(provider.motorcycles, category: _category, brand: brand, sort: _sort);

    Widget body;
    if (provider.isLoading) {
      body = const LoadingView();
    } else if (provider.error != null) {
      body = ErrorView(message: provider.error!, onRetry: provider.load);
    } else if (motorcycles.isEmpty) {
      body = EmptyView(_category == null
          ? 'Belum ada motor tersedia.'
          : 'Belum ada motor kategori ${_category!.label}.');
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: motorcycles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final m = motorcycles[i];
            return MotorcycleCard(
              motorcycle: m,
              period: period,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MotorcycleDetailScreen(plateNumber: m.plateNumber)),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pilih Motor'),
          Text(
            '${formatShortDate(period.start)} - ${formatShortDate(period.end)} • ${period.days} hari',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.white70),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Ubah tanggal',
            onPressed: _changePeriod,
            icon: const Icon(Icons.edit_calendar_outlined),
          ),
          if (brands.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Filter merek',
              icon: Badge(isLabelVisible: brand != null, child: const Icon(Icons.filter_alt_outlined)),
              // String kosong = semua merek (PopupMenuButton mengabaikan nilai null).
              onSelected: (value) => setState(() => _brand = value.isEmpty ? null : value),
              itemBuilder: (_) => [
                CheckedPopupMenuItem(value: '', checked: brand == null, child: const Text('Semua merek')),
                for (final b in brands)
                  CheckedPopupMenuItem(value: b, checked: brand == b, child: Text(b)),
              ],
            ),
          PopupMenuButton<MotorcycleSort>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (_) => [
              for (final s in MotorcycleSort.values) PopupMenuItem(value: s, child: Text(s.label)),
            ],
          ),
        ],
      ),
      body: Column(children: [
        const StepIndicator(current: 0),
        CategoryChips(selected: _category, onSelected: (c) => setState(() => _category = c)),
        Expanded(child: body),
      ]),
    );
  }
}
