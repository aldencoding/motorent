import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/rental_period.dart';

/// Membuka kalender rentang tanggal. Return null jika dibatalkan.
Future<RentalPeriod?> pickRentalPeriod(BuildContext context, RentalPeriod current) async {
  final today = DateUtils.dateOnly(DateTime.now());
  final valid = current.validFrom(today);
  final picked = await showDateRangePicker(
    context: context,
    firstDate: today,
    lastDate: DateTime(today.year + 1, today.month, today.day),
    initialDateRange: DateTimeRange(start: valid.start, end: valid.end),
    helpText: 'Pilih tanggal sewa',
    saveText: 'Pilih',
  );
  return picked == null ? null : RentalPeriod(picked.start, picked.end);
}

/// Tampilan "Mulai sewa - Selesai sewa" seperti form check-in / check-out.
class PeriodSelector extends StatelessWidget {
  const PeriodSelector({super.key, required this.period, this.onTap});
  final RentalPeriod period;

  /// Null berarti hanya tampilan (tidak bisa diubah).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: _date('Mulai sewa', period.start)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${period.days} hari',
                    style: const TextStyle(
                        color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              Expanded(child: _date('Selesai sewa', period.end, alignEnd: true)),
            ]),
            if (onTap != null) ...[
              const Divider(height: 20, color: AppColors.border),
              const Row(children: [
                Icon(Icons.edit_calendar_outlined, size: 16, color: AppColors.primaryLight),
                SizedBox(width: 6),
                Text('Ubah tanggal',
                    style: TextStyle(color: AppColors.primaryLight, fontSize: 12)),
              ]),
            ],
          ]),
        ),
      );

  Widget _date(String label, DateTime date, {bool alignEnd = false}) => Column(
        crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          const SizedBox(height: 2),
          Text(formatDayDate(date),
              textAlign: alignEnd ? TextAlign.end : TextAlign.start,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      );
}
