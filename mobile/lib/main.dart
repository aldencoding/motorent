import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/motorcycle_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/login_screen.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/customer/verification_screen.dart';
import 'services/admin_service.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/booking_service.dart';
import 'services/document_service.dart';
import 'services/motorcycle_service.dart';
import 'services/terms_service.dart';

void main() {
  runApp(const MotoRentApp());
}

class MotoRentApp extends StatelessWidget {
  const MotoRentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services (HTTP) -- dibuat sekali
        Provider(create: (_) => ApiClient()),
        ProxyProvider<ApiClient, AuthService>(update: (_, api, _) => AuthService(api)),
        ProxyProvider<ApiClient, MotorcycleService>(update: (_, api, _) => MotorcycleService(api)),
        ProxyProvider<ApiClient, BookingService>(update: (_, api, _) => BookingService(api)),
        ProxyProvider<ApiClient, AdminService>(update: (_, api, _) => AdminService(api)),
        ProxyProvider<ApiClient, TermsService>(update: (_, api, _) => TermsService(api)),
        ProxyProvider<ApiClient, DocumentService>(update: (_, api, _) => DocumentService(api)),
        // State management
        ChangeNotifierProvider(create: (c) => AuthProvider(c.read<AuthService>())..init()),
        ChangeNotifierProvider(create: (c) => MotorcycleProvider(c.read<MotorcycleService>())),
        ChangeNotifierProvider(create: (c) => BookingProvider(c.read<BookingService>())),
        ChangeNotifierProvider(create: (c) => AdminProvider(c.read<AdminService>())),
      ],
      child: MaterialApp(
        title: 'MotoRent',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Memilih halaman berdasarkan status login dan role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isLoggedIn) return const LoginScreen();
    if (auth.user!.isAdmin) return const AdminShell();
    // Pendaftar baru menyelesaikan langkah dokumen dulu.
    if (auth.user!.mustCompleteDocuments) return const VerificationScreen(signup: true);
    return const CustomerShell();
  }
}

