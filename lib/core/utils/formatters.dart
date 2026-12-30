import 'package:intl/intl.dart';

import '../config/app_info.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp.',
  decimalDigits: 0,
);

String formatRupiah(num value) => _rupiah.format(value);

/// Formatters selalu menampilkan waktu lokal perangkat (WIB di Indonesia).
/// Timestamp dari Supabase (`created_at`) berformat UTC, jadi harus dikonversi
/// ke lokal sebelum ditampilkan agar tidak tampil selisih +7 jam.
String formatLongDate(DateTime date) =>
    DateFormat('EEEE, d MMMM', 'id_ID').format(date.toLocal());

String formatHeaderDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date.toLocal());

String formatRealtimeClock(DateTime date) =>
    DateFormat('HH:mm:ss').format(date.toLocal());

String formatShortDate(DateTime date) =>
    DateFormat('EEE, d MMM', 'id_ID').format(date.toLocal());

String formatTime(DateTime date) => DateFormat('HH:mm').format(date.toLocal());

String formatMonthYear(DateTime date) =>
    DateFormat('MMMM yyyy', 'id_ID').format(date.toLocal());

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Label relatif untuk jadwal: "Hari Ini", "Besok", atau tanggal singkat.
String relativeDayLabel(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  if (isSameDay(date, today)) return 'Hari Ini';
  if (isSameDay(date, today.add(const Duration(days: 1)))) return 'Besok';
  if (isSameDay(date, today.subtract(const Duration(days: 1))))
    return 'Kemarin';
  return formatShortDate(date);
}

/// Normalisasi nomor WA ke format 628xxx yang dipakai bot & database.
String normalizeWaPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0')) digits = '62${digits.substring(1)}';
  if (digits.startsWith('8')) digits = '62$digits';
  return digits;
}

/// Tampilan nomor WA: 6281234567890 -> +62 812-3456-7890.
String displayWaPhone(String phone) {
  final digits = normalizeWaPhone(phone);
  if (digits.length < 10 || !digits.startsWith('62')) return phone;
  final local = digits.substring(2);
  final buffer = StringBuffer('+62 ');
  for (var i = 0; i < local.length; i++) {
    if (i == 3 || i == 7) buffer.write('-');
    buffer.write(local[i]);
  }
  return buffer.toString();
}

/// Mengembalikan nama toko yang dirapikan untuk baris kedua header,
/// atau `null` bila kosong atau sama dengan nama aplikasi ("Dapur Beku").
String? storeLabelFor(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.toLowerCase() == AppInfo.appName.toLowerCase()) {
    return null;
  }
  return trimmed;
}

/// Label aksesibilitas untuk kolom teks pada `FrostHeader`.
String headerSemanticsLabel({
  required String? storeLabel,
  required String dateLabel,
}) {
  if (storeLabel == null) {
    return '${AppInfo.appName}, $dateLabel';
  }
  return '${AppInfo.appName}, toko $storeLabel, $dateLabel';
}
