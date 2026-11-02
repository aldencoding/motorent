import 'package:intl/intl.dart';

String formatRupiah(num value) =>
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);

/// Menerima 'yyyy-MM-dd' -> '05 Nov 2026'
String formatDate(String isoDate) =>
    DateFormat('dd MMM yyyy').format(DateTime.parse(isoDate));

String toApiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
