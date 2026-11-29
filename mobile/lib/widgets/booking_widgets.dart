import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/booking.dart';
import 'common_widgets.dart';

/// Langkah pemesanan. Tahap pembayaran tinggal ditambahkan sebelum "E-Tiket".
const bookingSteps = ['Pilih Motor', 'Ringkasan', 'E-Tiket'];

class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.current, this.steps = bookingSteps});

  /// Index langkah yang sedang aktif (mulai dari 0).
  final int current;
  final List<String> steps;

  @override
  Widget build(BuildContext context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          for (var i = 0; i < steps.length; i++) Expanded(child: _step(i)),
        ]),
      );

  Widget _step(int i) {
    final reached = i <= current;
    final color = reached ? AppColors.primary : Colors.black26;
    Widget line(bool visible, bool active) => Expanded(
          child: Container(
            height: 2,
            color: !visible ? Colors.transparent : (active ? AppColors.primary : AppColors.border),
          ),
        );
    return Column(children: [
      Row(children: [
        line(i > 0, reached),
        CircleAvatar(
          radius: 12,
          backgroundColor: color,
          child: i < current
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12)),
        ),
        line(i < steps.length - 1, i < current),
      ]),
      const SizedBox(height: 4),
      Text(steps[i],
          style: TextStyle(
              fontSize: 11,
              color: reached ? AppColors.primary : AppColors.muted,
              fontWeight: i == current ? FontWeight.w600 : FontWeight.w400)),
    ]);
  }
}

/// Baris "label .... nilai".
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.emphasized = false});
  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                    fontSize: emphasized ? 17 : null,
                    color: emphasized ? AppColors.action : null)),
          ),
        ]),
      );
}

/// Kartu berjudul untuk halaman ringkasan.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );
}

/// Bar bawah: harga di kiri, tombol aksi di kanan.
class PriceBar extends StatelessWidget {
  const PriceBar({
    super.key,
    required this.label,
    required this.price,
    required this.buttonText,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final double price;
  final String buttonText;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text(formatRupiah(price),
                        style: const TextStyle(
                            color: AppColors.action, fontWeight: FontWeight.w700, fontSize: 19)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 172,
                child: FilledButton(
                  onPressed: loading ? null : onPressed,
                  child: loading
                      ? const SizedBox(
                          height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(buttonText, textAlign: TextAlign.center),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Kartu bergaya tiket untuk satu booking.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.booking, this.onTap});
  final Booking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.two_wheeler, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b.motorcycle?.name ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  Text(b.motorcycle?.plateNumber ?? '-',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
              StatusChip(b.status),
            ]),
          ),
          const _TicketDivider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(children: [
                Expanded(child: _date('Mulai', b.startDate, CrossAxisAlignment.start)),
                Text('${b.duration} hari',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                Expanded(child: _date('Selesai', b.endDate, CrossAxisAlignment.end)),
              ]),
              const SizedBox(height: 12),
              DetailRow('Kode booking', b.bookingCode),
              DetailRow('Total', formatRupiah(b.totalPrice), emphasized: true),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _date(String label, String isoDate, CrossAxisAlignment align) =>
      Column(crossAxisAlignment: align, children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
        Text(formatDayDate(DateTime.parse(isoDate)),
            textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ]);
}

/// Garis putus-putus dengan lekukan di kedua sisi, seperti sobekan tiket.
class _TicketDivider extends StatelessWidget {
  const _TicketDivider();

  @override
  Widget build(BuildContext context) {
    const notch = SizedBox(
      width: 10,
      height: 20,
      child: ColoredBox(color: AppColors.background),
    );
    return Row(children: [
      const ClipRRect(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(10)),
        child: notch,
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (_, constraints) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < constraints.maxWidth ~/ 10; i++)
                const SizedBox(width: 5, height: 1, child: ColoredBox(color: Colors.black26)),
            ],
          ),
        ),
      ),
      const ClipRRect(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(10)),
        child: notch,
      ),
    ]);
  }
}
