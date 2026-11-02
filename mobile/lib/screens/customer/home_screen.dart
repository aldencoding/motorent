import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/motorcycle_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motorcycle_card.dart';
import 'motorcycle_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<MotorcycleProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MotorcycleProvider>();
    final name = context.watch<AuthProvider>().user?.name ?? '';

    Widget body;
    if (provider.isLoading && provider.motorcycles.isEmpty) {
      body = const LoadingView();
    } else if (provider.error != null) {
      body = ErrorView(message: provider.error!, onRetry: provider.load);
    } else if (provider.motorcycles.isEmpty) {
      body = const EmptyView('Belum ada motor tersedia.');
    } else {
      body = RefreshIndicator(
        onRefresh: provider.load,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: provider.motorcycles.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final m = provider.motorcycles[i];
            return MotorcycleCard(
              motorcycle: m,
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
      appBar: AppBar(title: Text('Halo, $name')),
      body: body,
    );
  }
}
