import 'package:intl/intl.dart';

String formatRupiah(num value) =>
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);

/// Menerima 'yyyy-MM-dd' -> '05 Nov 2026'
String formatDate(String isoDate) =>
    DateFormat('dd MMM yyyy').format(DateTime.parse(isoDate));

String toApiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Waktu dari server (UTC) ditampilkan dalam jam perangkat. Contoh: '29 Nov 2026, 20:15'
String formatDateTime(DateTime value) {
  final t = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day} ${_months[t.month - 1]} ${t.year}, ${two(t.hour)}:${two(t.minute)}';
}

/// Angka ringkas untuk grafik. Contoh: 0 -> '0', 80000 -> '80rb', 1250000 -> '1,3jt'
String formatCompact(int value) {
  if (value >= 1000000) {
    final millions = (value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1);
    return '${millions.replaceAll('.', ',')}jt';
  }
  return value >= 1000 ? '${(value / 1000).round()}rb' : '$value';
}

/// Contoh: 'Sen'
String dayName(DateTime date) => _days[date.weekday - 1];

/// Contoh: 'Sen, 23 Nov 2026'
String formatDayDate(DateTime date) =>
    '${_days[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} ${date.year}';

/// Contoh: '23 Nov'
String formatShortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';
