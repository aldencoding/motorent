import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorent/models/booking.dart';
import 'package:motorent/providers/booking_provider.dart';
import 'package:motorent/screens/customer/e_ticket_screen.dart';
import 'package:motorent/screens/customer/payment_screen.dart';
import 'package:motorent/services/booking_service.dart';
import 'package:provider/provider.dart';

Booking booking(String status, {Map<String, dynamic>? payment, Duration left = const Duration(minutes: 59)}) =>
    Booking.fromJson({
      'booking_code': 'MR-1',
      'start_date': '2026-12-01',
      'end_date': '2026-12-02',
      'duration': 2,
      'price_per_day': '80000.00',
      'total_price': '160000.00',
      'status': status,
      'payment_expires_at': DateTime.now().add(left).toUtc().toIso8601String(),
      'payment': payment,
    });

class FakeBookingService implements BookingService {
  Booking next = booking('awaiting_payment');
  int checks = 0;

  @override
  Future<String> pay(String bookingCode) async => 'https://app.sandbox.midtrans.com/snap/v3/redirection/x';

  @override
  Future<Booking> checkPayment(String bookingCode) async {
    checks++;
    return next;
  }

  @override
  Future<List<Booking>> getMine() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> open(WidgetTester tester, FakeBookingService service, List<Uri> opened) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<BookingService>.value(value: service),
        ChangeNotifierProvider(create: (_) => BookingProvider(service)),
      ],
      child: MaterialApp(
        home: PaymentScreen(
          booking: booking('awaiting_payment'),
          openUrl: (url) async {
            opened.add(url);
            return true;
          },
        ),
      ),
    ));
  }

  testWidgets('Membuka Midtrans lalu pindah ke e-tiket setelah backend menyatakan lunas', (tester) async {
    final service = FakeBookingService();
    final opened = <Uri>[];
    await open(tester, service, opened);

    await tester.tap(find.text('Bayar Sekarang'));
    await tester.pump();
    expect(opened.single.host, 'app.sandbox.midtrans.com');

    await tester.pump(const Duration(seconds: 5)); // masih belum dibayar
    expect(find.byType(ETicketScreen), findsNothing);

    service.next = booking('approved', payment: {'status': 'paid', 'payment_type': 'qris'});
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(ETicketScreen), findsOneWidget);

    final checks = service.checks;
    await tester.pump(const Duration(seconds: 30)); // polling berhenti
    expect(service.checks, checks);
  });

  testWidgets('Pesanan kedaluwarsa tidak bisa dibayar', (tester) async {
    final service = FakeBookingService()..next = booking('expired');
    await open(tester, service, []);

    await tester.tap(find.text('Cek status pembayaran'));
    await tester.pumpAndSettle();

    expect(find.text('Bayar Sekarang'), findsNothing);
    expect(find.textContaining('sudah tidak bisa dibayar'), findsOneWidget);
  });

  test('Pembayaran pada pesanan tidak aktif ditandai perlu refund', () {
    expect(booking('cancelled', payment: {'status': 'paid'}).needsRefund, isTrue);
    expect(booking('approved', payment: {'status': 'paid'}).needsRefund, isFalse);
    expect(booking('awaiting_payment').isOngoing, isTrue);
    expect(booking('expired').isOngoing, isFalse);
  });
}
