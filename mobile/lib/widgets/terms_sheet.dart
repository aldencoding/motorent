import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../core/theme.dart';
import '../models/terms.dart';
import '../services/terms_service.dart';
import 'common_widgets.dart';

/// Menampilkan S&K sebelum memesan.
/// Return versi yang disetujui, atau null jika ditutup tanpa menyetujui.
Future<String?> showTermsSheet(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => const FractionallySizedBox(heightFactor: 0.9, child: TermsSheet()),
    );

class TermsSheet extends StatefulWidget {
  const TermsSheet({super.key});

  @override
  State<TermsSheet> createState() => _TermsSheetState();
}

class _TermsSheetState extends State<TermsSheet> {
  Terms? _terms;
  String? _error;
  bool _agreed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Selalu ambil dari server agar yang disetujui adalah versi terbaru.
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final terms = await context.read<TermsService>().getLatest();
      if (mounted) setState(() => _terms = terms);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final terms = _terms;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
        child: Row(children: [
          const Expanded(
            child: Text('Syarat & Ketentuan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ]),
      ),
      const Divider(height: 1, color: AppColors.border),
      Expanded(
        child: _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : terms == null
                ? const LoadingView()
                : ListView(padding: const EdgeInsets.all(20), children: [
                    for (var i = 0; i < terms.sections.length; i++) ...[
                      Text('${i + 1}. ${terms.sections[i].title}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(terms.sections[i].body,
                          style: const TextStyle(color: AppColors.muted, height: 1.5)),
                      const SizedBox(height: 16),
                    ],
                    Text('Versi ${terms.version}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
      ),
      const Divider(height: 1, color: AppColors.border),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          value: _agreed,
          onChanged: terms == null || _error != null
              ? null
              : (value) => setState(() => _agreed = value ?? false),
          title: const Text('Saya telah membaca dan menyetujui Syarat & Ketentuan.',
              style: TextStyle(fontSize: 13)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: FilledButton(
          onPressed: _agreed && terms != null ? () => Navigator.pop(context, terms.version) : null,
          child: const Text('Setuju & Pesan'),
        ),
      ),
    ]);
  }
}
