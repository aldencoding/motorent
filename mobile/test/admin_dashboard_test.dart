import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorent/core/formatters.dart';
import 'package:motorent/core/motorcycle_filter.dart';
import 'package:motorent/models/dashboard_stats.dart';
import 'package:motorent/models/motorcycle.dart';
import 'package:motorent/models/motorcycle_category.dart';
import 'package:motorent/providers/admin_provider.dart';
import 'package:motorent/screens/admin/admin_dashboard_screen.dart';
import 'package:motorent/services/admin_service.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> dashboardJson({bool empty = false}) => {
      'today': '2026-12-06',
      'total_motorcycles': empty ? 0 : 4,
      'unpaid_bookings': 0,
      'pending_bookings': 0,
      'action': {
        'overdue_returns': empty ? 0 : 2,
        'pickups_today': 0,
        'returns_today': 0,
        'needs_refund': 0,
      },
      'revenue': {
        'today': empty ? 0 : 300000,
        'this_month': empty ? 0 : 600000,
        'last_month': empty ? 0 : 500000,
        'last_7_days': [
          for (var d = 0; d < 7; d++)
            {'date': '2026-12-0${d + 1}', 'total': empty ? 0 : d * 1250000},
        ],
      },
      'fleet': {'rented': empty ? 0 : 2, 'ready': empty ? 0 : 2, 'maintenance': 0, 'unavailable': 0, 'inactive': 0},
      'categories': [
        for (final c in MotorcycleCategory.values)
          {'category': c.name, 'total': empty ? 0 : 2, 'rented': empty ? 0 : 1},
      ],
      'top_motorcycles': empty
          ? []
          : [
              {'plate_number': 'B 1234 ABCDEF', 'name': 'Kawasaki Ninja ZX-25R SE ABS', 'bookings': 12, 'revenue': 125000000},
            ],
      'recent_bookings': [],
    };

class FakeAdminService implements AdminService {
  FakeAdminService(this.json);
  final Map<String, dynamic> json;

  @override
  Future<DashboardStats> getDashboard() async => DashboardStats.fromJson(json);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // Layar sempit & tinggi: semua bagian dirender dan teks yang meluber akan menggagalkan tes.
  Future<void> open(WidgetTester tester, Map<String, dynamic> json, VoidCallback onOpenBookings) async {
    tester.view.physicalSize = const Size(320, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AdminProvider(FakeAdminService(json)),
      child: MaterialApp(
          home: AdminDashboardScreen(onOpenBookings: onOpenBookings, onOpenCustomers: () {})),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Dashboard menampilkan ringkasan dan membuka daftar booking', (tester) async {
    var opened = 0;
    await open(tester, dashboardJson(), () => opened++);

    expect(find.text('Terlambat kembali'), findsOneWidget);
    expect(find.text('Diambil hari ini'), findsNothing); // nol tidak ditampilkan
    expect(find.textContaining('20% dibanding'), findsOneWidget);
    expect(find.text('Motor terlaris bulan ini'), findsOneWidget);

    await tester.tap(find.text('Terlambat kembali'));
    expect(opened, 1);
  });

  testWidgets('Dashboard kosong tetap rapi', (tester) async {
    await open(tester, dashboardJson(empty: true), () {});

    expect(find.text('Tidak ada yang mendesak saat ini.'), findsOneWidget);
    expect(find.text('Belum ada penyewaan lunas bulan ini.'), findsOneWidget);
    expect(find.text('Belum ada'), findsNWidgets(MotorcycleCategory.values.length));
  });

  test('Filter kategori dan angka ringkas', () {
    Motorcycle motor(String category) => Motorcycle.fromJson({
          'name': category, 'brand': 'X', 'model': 'X', 'year': 2022, 'plate_number': category,
          'price_per_day': 1, 'status': 'available', 'is_active': true, 'category': category,
        });
    final list = [motor('matic'), motor('moge'), motor('tidak-dikenal')];

    expect(filterMotorcycles(list, category: MotorcycleCategory.moge).single.name, 'moge');
    expect(filterMotorcycles(list, category: MotorcycleCategory.matic).length, 2);
    expect(formatCompact(0), '0');
    expect(formatCompact(80000), '80rb');
    expect(formatCompact(2000000), '2jt');
    expect(formatCompact(1250000), '1,3jt');
  });
}
