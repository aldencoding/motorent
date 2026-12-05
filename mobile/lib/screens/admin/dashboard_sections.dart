import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/dashboard_stats.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';

/// Hal yang perlu dikerjakan admin. Hanya yang jumlahnya lebih dari nol yang tampil.
class ActionSection extends StatelessWidget {
  const ActionSection(
      {super.key, required this.stats, required this.onOpenBookings, required this.onOpenCustomers});
  final DashboardStats stats;
  final VoidCallback onOpenBookings;
  final VoidCallback onOpenCustomers;

  static const _verification = 'Menunggu verifikasi';

  @override
  Widget build(BuildContext context) {
    final a = stats.action;
    final items = [
      (a.overdueReturns, 'Terlambat kembali', 'Tandai selesai setelah motor diterima', Icons.warning_amber, Colors.red),
      (a.pendingVerifications, _verification, 'Periksa dokumen penyewa', Icons.badge_outlined, Colors.indigo),
      (a.needsRefund, 'Perlu refund', 'Dibayar untuk pesanan tidak aktif', Icons.currency_exchange, Colors.red),
      (stats.pendingBookings, 'Perlu persetujuan', 'Booking lama menunggu keputusan', Icons.pending_actions, Colors.deepOrange),
      (a.pickupsToday, 'Diambil hari ini', 'Siapkan motor', Icons.logout, Colors.blue),
      (a.returnsToday, 'Kembali hari ini', 'Periksa kondisi motor', Icons.login, Colors.teal),
      (stats.unpaidBookings, 'Menunggu pembayaran', 'Tanggal motor sedang ditahan', Icons.hourglass_empty, Colors.orange),
    ].where((item) => item.$1 > 0).toList();

    return SectionCard(title: 'Perlu tindakan', children: [
      if (items.isEmpty)
        const Row(children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Expanded(child: Text('Tidak ada yang mendesak saat ini.')),
        ]),
      for (final (count, title, subtitle, icon, color) in items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          onTap: title == _verification ? onOpenCustomers : onOpenBookings,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          trailing: Text('$count',
              style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w700)),
        ),
    ]);
  }
}

class RevenueSection extends StatelessWidget {
  const RevenueSection({super.key, required this.revenue});
  final Revenue revenue;

  @override
  Widget build(BuildContext context) {
    final change = revenue.changePercent;
    return SectionCard(title: 'Pendapatan', children: [
      const Text('Bulan ini', style: TextStyle(color: AppColors.muted, fontSize: 12)),
      Text(formatRupiah(revenue.thisMonth),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.primary)),
      if (change != null)
        Text('${change >= 0 ? '▲' : '▼'} ${change.abs()}% dibanding total bulan lalu',
            style: TextStyle(fontSize: 12, color: change >= 0 ? Colors.green.shade700 : Colors.red.shade700)),
      const SizedBox(height: 8),
      DetailRow('Hari ini', formatRupiah(revenue.today)),
      DetailRow('Bulan lalu', formatRupiah(revenue.lastMonth)),
      const SizedBox(height: 12),
      const Text('7 hari terakhir', style: TextStyle(color: AppColors.muted, fontSize: 12)),
      const SizedBox(height: 8),
      _BarChart(days: revenue.lastSevenDays),
      const SizedBox(height: 8),
      const Text('Dari pembayaran Midtrans yang lunas (mode uji coba).',
          style: TextStyle(color: AppColors.muted, fontSize: 11)),
    ]);
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.days});
  final List<DailyRevenue> days;

  static const _barHeight = 80.0;

  @override
  Widget build(BuildContext context) {
    final highest = days.fold(0, (max, d) => d.total > max ? d.total : max);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final d in days)
        Expanded(
          child: Semantics(
            label: '${formatDayDate(d.date)}: ${formatRupiah(d.total)}',
            excludeSemantics: true,
            child: Tooltip(
              message: '${formatDayDate(d.date)}\n${formatRupiah(d.total)}',
              child: Column(children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(d.total == 0 ? '' : formatCompact(d.total),
                      style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                ),
                const SizedBox(height: 2),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  // Batang nol tetap terlihat tipis sebagai penanda hari.
                  height: highest == 0 ? 2 : 2 + (_barHeight - 2) * d.total / highest,
                  decoration: BoxDecoration(
                    color: d.total == 0
                        ? AppColors.border
                        : (d == days.last ? AppColors.accent : AppColors.primaryLight),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(dayName(d.date), style: const TextStyle(fontSize: 11)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class FleetSection extends StatelessWidget {
  const FleetSection({super.key, required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final f = stats.fleet;
    final groups = [
      ('Sedang disewa', f.rented, Colors.blue),
      ('Siap disewa', f.ready, Colors.green),
      ('Perawatan', f.maintenance, Colors.orange),
      ('Tidak tersedia', f.unavailable, Colors.red),
      ('Nonaktif', f.inactive, Colors.grey),
    ];
    return SectionCard(title: 'Kondisi armada (${stats.totalMotorcycles} motor)', children: [
      if (stats.totalMotorcycles > 0)
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (_, count, color) in groups)
                if (count > 0) Expanded(flex: count, child: ColoredBox(color: color)),
            ]),
          ),
        ),
      const SizedBox(height: 8),
      for (final (label, count, color) in groups)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text('$count', style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
    ]);
  }
}

class CategorySection extends StatelessWidget {
  const CategorySection({super.key, required this.categories});
  final List<CategoryStat> categories;

  @override
  Widget build(BuildContext context) => SectionCard(title: 'Per kategori', children: [
        for (final c in categories)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              SizedBox(width: 84, child: Text(c.category.label)),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: c.total == 0 ? 0 : c.rented / c.total,
                    minHeight: 8,
                    backgroundColor: AppColors.border,
                  ),
                ),
              ),
              SizedBox(
                width: 92,
                child: Text(c.total == 0 ? 'Belum ada' : '${c.rented}/${c.total} disewa',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            ]),
          ),
      ]);
}

class TopMotorcycleSection extends StatelessWidget {
  const TopMotorcycleSection({super.key, required this.motorcycles});
  final List<TopMotorcycle> motorcycles;

  @override
  Widget build(BuildContext context) => SectionCard(title: 'Motor terlaris bulan ini', children: [
        if (motorcycles.isEmpty)
          const Text('Belum ada penyewaan lunas bulan ini.', style: TextStyle(color: AppColors.muted)),
        for (var i = 0; i < motorcycles.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
            title: Text(motorcycles[i].name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${motorcycles[i].plateNumber} • ${motorcycles[i].bookings}x disewa'),
            trailing: Text(formatRupiah(motorcycles[i].revenue),
                style: const TextStyle(color: AppColors.action, fontWeight: FontWeight.w600)),
          ),
      ]);
}

class RecentBookingSection extends StatelessWidget {
  const RecentBookingSection({super.key, required this.stats, required this.onOpenBookings});
  final DashboardStats stats;
  final VoidCallback onOpenBookings;

  @override
  Widget build(BuildContext context) => SectionCard(title: 'Booking terbaru', children: [
        if (stats.recentBookings.isEmpty)
          const Text('Belum ada booking.', style: TextStyle(color: AppColors.muted)),
        for (final b in stats.recentBookings)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            onTap: onOpenBookings,
            title: Text(b.motorcycle?.name ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${b.user?.name ?? '-'} • ${formatShortDate(DateTime.parse(b.startDate))}'
                ' - ${formatShortDate(DateTime.parse(b.endDate))}'),
            trailing: StatusChip(b.status),
          ),
        if (stats.recentBookings.isNotEmpty)
          TextButton(onPressed: onOpenBookings, child: const Text('Lihat semua booking')),
      ]);
}
