import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/motorcycle.dart';
import 'common_widgets.dart';
import 'motorcycle_image.dart';

class MotorcycleCard extends StatelessWidget {
  const MotorcycleCard({super.key, required this.motorcycle, required this.onTap, this.trailing});
  final Motorcycle motorcycle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final m = motorcycle;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          MotorcycleImage(url: m.imageUrl, height: 130),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  Text('${m.brand} • ${m.year} • ${m.plateNumber}',
                      style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('${formatRupiah(m.pricePerDay)} / hari',
                      style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                StatusChip(m.isActive ? m.status : 'inactive'),
                if (trailing != null) trailing!,
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
