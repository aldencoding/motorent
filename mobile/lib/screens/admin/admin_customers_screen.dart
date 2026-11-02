import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../widgets/common_widgets.dart';

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AdminProvider>().loadCustomers());
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    Widget body;
    if (admin.isLoading && admin.customers.isEmpty) {
      body = const LoadingView();
    } else if (admin.error != null && admin.customers.isEmpty) {
      body = ErrorView(message: admin.error!, onRetry: admin.loadCustomers);
    } else if (admin.customers.isEmpty) {
      body = const EmptyView('Belum ada customer.');
    } else {
      body = RefreshIndicator(
        onRefresh: admin.loadCustomers,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: admin.customers.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final c = admin.customers[i];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(c.name),
                subtitle: Text('${c.email}\n${c.phone ?? '-'}'),
                isThreeLine: true,
                trailing: Text('${c.bookingsCount ?? 0} booking'),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('Daftar Customer')), body: body);
  }
}

