import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../widgets/common_widgets.dart';
import 'customer_verification_screen.dart';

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

    // Yang menunggu diperiksa ditaruh paling atas.
    final customers = [
      ...admin.customers.where((c) => c.verificationStatus == 'pending'),
      ...admin.customers.where((c) => c.verificationStatus != 'pending'),
    ];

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
          itemCount: customers.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final c = customers[i];
            return Card(
              child: ListTile(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CustomerVerificationScreen(email: c.email)),
                  );
                  admin.loadCustomers();
                },
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(c.name),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.email, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${c.phone ?? '-'} • ${c.bookingsCount ?? 0} booking'),
                  const SizedBox(height: 4),
                  StatusChip(c.verificationStatus),
                ]),
                trailing: const Icon(Icons.chevron_right),
              ),
            );
          },
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('Daftar Customer')), body: body);
  }
}

