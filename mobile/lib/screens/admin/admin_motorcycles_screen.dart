import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/motorcycle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_card.dart';
import 'motorcycle_form_screen.dart';

class AdminMotorcyclesScreen extends StatefulWidget {
  const AdminMotorcyclesScreen({super.key});

  @override
  State<AdminMotorcyclesScreen> createState() => _AdminMotorcyclesScreenState();
}

class _AdminMotorcyclesScreenState extends State<AdminMotorcyclesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<MotorcycleProvider>().load());
  }

  void _openForm([int? index]) {
    final provider = context.read<MotorcycleProvider>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MotorcycleFormScreen(motorcycle: index == null ? null : provider.motorcycles[index]),
      ),
    );
  }

  Future<void> _delete(String plateNumber, String name) async {
    final ok = await confirmDialog(context, 'Hapus motor?',
        '$name akan dihapus. Jika sudah punya booking, motor hanya dinonaktifkan.');
    if (!ok || !mounted) return;
    final error = await context.read<MotorcycleProvider>().remove(plateNumber);
    if (!mounted) return;
    showSnack(context, error ?? 'Motor berhasil diproses.', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MotorcycleProvider>();

    Widget body;
    if (provider.isLoading && provider.motorcycles.isEmpty) {
      body = const LoadingView();
    } else if (provider.error != null) {
      body = ErrorView(message: provider.error!, onRetry: provider.load);
    } else if (provider.motorcycles.isEmpty) {
      body = const EmptyView('Belum ada data motor.');
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: provider.motorcycles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final m = provider.motorcycles[i];
            return MotorcycleCard(
              motorcycle: m,
              onTap: () => _openForm(i),
              trailing: IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _delete(m.plateNumber, m.name),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Motor')),
      body: body,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }
}

