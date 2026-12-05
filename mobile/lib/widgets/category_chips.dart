import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/motorcycle_category.dart';

/// Baris pilihan kategori yang bisa digeser. Null = semua kategori.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.wrap = false,
  });
  final MotorcycleCategory? selected;
  final ValueChanged<MotorcycleCategory?> onSelected;
  final EdgeInsets padding;

  /// True: pilihan dibungkus ke baris berikutnya sehingga semuanya terlihat.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final pills = [
      for (final category in <MotorcycleCategory?>[null, ...MotorcycleCategory.values])
        _Pill(
          label: category?.label ?? 'Semua',
          selected: selected == category,
          onTap: () => onSelected(category),
        ),
    ];
    if (wrap) {
      return Padding(padding: padding, child: Wrap(spacing: 8, runSpacing: 8, children: pills));
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(children: [
        for (final pill in pills)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: pill.selected ? _Reveal(child: pill) : pill,
          ),
      ]),
    );
  }
}

/// Menggeser baris agar pilihan aktif terlihat (misal kategori terakhir dipilih dari beranda).
class _Reveal extends StatefulWidget {
  const _Reveal({required this.child});
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Dibuat dari widget teks biasa agar lebarnya ikut dihitung ulang saat font selesai dimuat
/// (label ChoiceChip bisa terpotong jika chip dibuat sebelum font siap).
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.primary : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: selected ? Colors.white : AppColors.primary)),
            ),
          ),
        ),
      );
}
