import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/motorcycle.dart';
import '../models/rental_period.dart';
import 'common_widgets.dart';
import 'motorcycle_image.dart';

/// Kartu hasil pencarian. Jika [period] diisi, ditampilkan juga perkiraan total.
class MotorcycleCard extends StatelessWidget {
  const MotorcycleCard({
    super.key,
    required this.motorcycle,
    required this.onTap,
    this.period,
    this.trailing,
  });
  final Motorcycle motorcycle;
  final VoidCallback onTap;
  final RentalPeriod? period;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final m = motorcycle;
    // Customer (ada period): motor yang tidak bisa disewa diredupkan.
    final dimmed = period != null && !m.canBeRented;
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: MotorcycleImage(url: m.imageUrl, height: 88, width: 96),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    Text('${m.category.label} • ${m.brand} • ${m.year}\n${m.plateNumber}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 6),
                    StatusChip(m.displayStatus),
                  ]),
                ),
                if (trailing != null) trailing!,
              ]),
              const Divider(height: 20, color: AppColors.border),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (period != null)
                  Expanded(
                    child: Text('Estimasi ${period!.days} hari\n${formatRupiah(period!.estimate(m.pricePerDay))}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  )
                else
                  const Spacer(),
                Text(formatRupiah(m.pricePerDay),
                    style: const TextStyle(
                        color: AppColors.action, fontWeight: FontWeight.w700, fontSize: 17)),
                const Text(' /hari', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
