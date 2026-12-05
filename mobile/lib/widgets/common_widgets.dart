import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/admin_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/motorcycle_provider.dart';

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red.shade700 : Colors.green.shade700,
    ));
}

/// Konfirmasi ya/tidak. Return true jika user memilih ya.
Future<bool> confirmDialog(BuildContext context, String title, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tidak')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ya')),
      ],
    ),
  );
  return result ?? false;
}

/// Logout + bersihkan data provider agar tidak tercampur antar akun.
Future<void> performLogout(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final motors = context.read<MotorcycleProvider>();
  final bookings = context.read<BookingProvider>();
  final admin = context.read<AdminProvider>();
  await auth.logout();
  motors.clear();
  bookings.clear();
  admin.clear();
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inbox_outlined, size: 56, color: Colors.black26),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
          ]),
        ),
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;

  static const _styles = {
    'verified': ('Terverifikasi', Colors.green),
    'unverified': ('Belum lengkap', Colors.grey),
    'incomplete': ('Belum lengkap', Colors.grey),
    'awaiting_payment': ('Belum dibayar', Colors.orange),
    'expired': ('Kedaluwarsa', Colors.grey),
    'pending': ('Menunggu', Colors.orange),
    'approved': ('Disetujui', Colors.blue),
    'rejected': ('Ditolak', Colors.red),
    'cancelled': ('Dibatalkan', Colors.grey),
    'completed': ('Selesai', Colors.green),
    'available': ('Tersedia', Colors.green),
    'unavailable': ('Tidak tersedia', Colors.red),
    'maintenance': ('Perawatan', Colors.orange),
    'booked': ('Sudah dipesan', Colors.red),
    'inactive': ('Nonaktif', Colors.grey),
  };

  @override
  Widget build(BuildContext context) {
    final (label, color) = _styles[status] ?? (status, Colors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color.shade700, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
