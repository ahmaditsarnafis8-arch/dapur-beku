import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('formatters waktu lokal', () {
    // Timestamp created_at dari Supabase selalu UTC (+00:00).
    // Contoh pesanan DB-7596: 11:37 UTC == 18:37 WIB (UTC+7).
    final utc = DateTime.utc(2026, 12, 29, 11, 37, 57);
    final local = utc.toLocal();

    test('formatTime mengonversi UTC ke jam lokal perangkat', () {
      expect(formatTime(utc), DateFormat('HH:mm').format(local));
      expect(formatTime(local), DateFormat('HH:mm').format(local));
    });

    test('formatRealtimeClock mengonversi UTC ke jam lokal perangkat', () {
      expect(formatRealtimeClock(utc), DateFormat('HH:mm:ss').format(local));
    });

    test('formatter tanggal mengonversi UTC ke tanggal lokal perangkat', () {
      expect(formatLongDate(utc), DateFormat('EEEE, d MMMM', 'id_ID').format(local));
      expect(formatHeaderDate(utc), DateFormat('d MMM yyyy', 'id_ID').format(local));
      expect(formatShortDate(utc), DateFormat('EEE, d MMM', 'id_ID').format(local));
      expect(formatMonthYear(utc), DateFormat('MMMM yyyy', 'id_ID').format(local));
    });
  });
}
