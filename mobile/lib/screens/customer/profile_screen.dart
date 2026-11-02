import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';

/// Dipakai customer; admin juga memakainya di tab Akun/Logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.primary,
          child: Icon(Icons.person, size: 44, color: Colors.white),
        ),
        const SizedBox(height: 12),
        Center(child: Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        Center(child: Text(user.role.toUpperCase(), style: const TextStyle(color: AppColors.accent))),
        const SizedBox(height: 24),
        Card(
          child: Column(children: [
            ListTile(leading: const Icon(Icons.email_outlined), title: Text(user.email)),
            ListTile(leading: const Icon(Icons.phone_outlined), title: Text(user.phone ?? '-')),
            ListTile(leading: const Icon(Icons.home_outlined), title: Text(user.address ?? '-')),
          ]),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () async {
            if (await confirmDialog(context, 'Logout', 'Keluar dari akun ini?') && context.mounted) {
              await performLogout(context);
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
        ),
      ]),
    );
  }
}
