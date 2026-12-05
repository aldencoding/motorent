import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/verification_widgets.dart';
import 'verification_screen.dart';

/// Dipakai customer; admin juga memakainya di tab Akun/Logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        GradientHeader(
          child: Column(children: [
            const CircleAvatar(
              radius: 38,
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 42, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            Text(user.name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text(user.isAdmin ? 'Admin' : 'Penyewa',
                style: const TextStyle(color: Colors.white70)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            if (!user.isAdmin) ...[
              VerificationBanner(
                user: user,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const VerificationScreen()),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Column(children: [
                _info(Icons.email_outlined, 'Email', user.email),
                const Divider(height: 1, color: AppColors.border),
                _info(Icons.phone_outlined, 'No. HP', user.phone ?? '-'),
                const Divider(height: 1, color: AppColors.border),
                _info(Icons.home_outlined, 'Alamat', user.address ?? '-'),
              ]),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700, minimumSize: const Size.fromHeight(50)),
              onPressed: () async {
                if (await confirmDialog(context, 'Logout', 'Keluar dari akun ini?') &&
                    context.mounted) {
                  await performLogout(context);
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _info(IconData icon, String label, String value) => ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        subtitle: Text(value, style: const TextStyle(fontSize: 14)),
      );
}
