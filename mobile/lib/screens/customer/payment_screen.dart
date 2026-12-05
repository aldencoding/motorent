import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../services/booking_service.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'e_ticket_screen.dart';

Future<bool> _openInBrowser(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// Menunggu pembayaran. Halaman Midtrans dibuka di browser; status lunas selalu
/// ditanyakan ke backend (aplikasi tidak pernah menentukan sendiri).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.booking,
    this.openUrl = _openInBrowser,
    this.pollInterval = const Duration(seconds: 5),
  });
  final Booking booking;
  final Future<bool> Function(Uri url) openUrl;
  final Duration pollInterval;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> with WidgetsBindingObserver {
  late Booking _booking = widget.booking;
  Timer? _clock;
  Timer? _poll;
  bool _opening = false;
  bool _checking = false;
  bool _finished = false;
  bool _checkedAfterDeadline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  // Penyewa kembali dari halaman pembayaran.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  Duration get _remaining {
    final left = _booking.paymentExpiresAt?.difference(DateTime.now()) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }

  void _tick() {
    if (!mounted || !_booking.canPay) return;
    if (_remaining == Duration.zero && !_checkedAfterDeadline) {
      _checkedAfterDeadline = true;
      _check(silent: true);
    }
    setState(() {});
  }

  Future<void> _pay() async {
    setState(() => _opening = true);
    try {
      final url = await context.read<BookingService>().pay(_booking.bookingCode);
      final opened = await widget.openUrl(Uri.parse(url));
      if (!mounted) return;
      if (!opened) {
        showSnack(context, 'Tidak bisa membuka halaman pembayaran.', error: true);
      } else {
        _poll ??= Timer.periodic(widget.pollInterval, (_) => _check(silent: true));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.detail, error: true);
      _check(silent: true); // mungkin statusnya sudah berubah
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking || _finished || !mounted) return;
    _checking = true;
    if (!silent) setState(() {});
    try {
      final booking = await context.read<BookingService>().checkPayment(_booking.bookingCode);
      if (!mounted) return;
      _booking = booking;
      if (!booking.canPay) {
        _finish(booking);
      } else if (!silent) {
        showSnack(context, 'Pembayaran belum diterima.');
      }
    } on ApiException catch (e) {
      if (mounted && !silent) showSnack(context, e.message, error: true);
    } finally {
      _checking = false;
      if (mounted) setState(() {});
    }
  }

  void _finish(Booking booking) {
    _finished = true;
    _clock?.cancel();
    _poll?.cancel();
    context.read<BookingProvider>().load();
    if (booking.status == 'approved') {
      // Ganti halaman ini agar tombol kembali tidak membuka layar bayar lagi.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ETicketScreen(booking: booking)),
      );
    }
  }

  String _countdown(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = d.inHours > 0 ? '${two(d.inHours)}:' : '';
    return '$hours${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: Column(children: [
        const StepIndicator(current: 2),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (b.canPay)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    const Text('Selesaikan pembayaran dalam',
                        style: TextStyle(color: AppColors.muted)),
                    Text(
                      _remaining == Duration.zero ? 'Waktu habis' : _countdown(_remaining),
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.action),
                    ),
                    const Text('Tanggal motor ditahan untuk Anda sampai batas waktu ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ]),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    b.needsRefund
                        ? 'Pembayaran diterima, tetapi pesanan sudah tidak aktif. Hubungi admin untuk pengembalian dana.'
                        : 'Pesanan ini sudah tidak bisa dibayar. Silakan buat pesanan baru.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TicketCard(booking: b),
            const SizedBox(height: 16),
            if (b.canPay) ...[
              FilledButton.icon(
                onPressed: (_opening || _remaining == Duration.zero) ? null : _pay,
                icon: const Icon(Icons.lock_outline),
                label: Text(_opening ? 'Membuka...' : 'Bayar Sekarang'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: _checking ? null : _check,
                child: const Text('Cek status pembayaran'),
              ),
              const SizedBox(height: 8),
              const Text('Pembayaran diproses Midtrans (mode uji coba / sandbox).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: Text(b.canPay ? 'Bayar nanti' : 'Kembali ke Beranda'),
            ),
          ]),
        ),
      ]),
    );
  }
}
