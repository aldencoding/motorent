import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Header biru bergradasi dengan sudut bawah melengkung.
/// [overlap] memberi ruang agar kartu di bawahnya bisa menumpuk ke header.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.overlap = 0});
  final Widget child;
  final double overlap;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.headerGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + overlap),
            child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
          ),
        ),
      );
}
