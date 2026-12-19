import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('storeLabelFor', () {
    test('mengembalikan null untuk string kosong dan spasi saja', () {
      expect(storeLabelFor(''), isNull);
      expect(storeLabelFor('   '), isNull);
      expect(storeLabelFor('\t\n '), isNull);
    });

    test('mengembalikan null bila sama dengan nama aplikasi (case-insensitive)', () {
      expect(storeLabelFor('Dapur Beku'), isNull);
      expect(storeLabelFor('  dapur beku '), isNull);
      expect(storeLabelFor('DAPUR BEKU'), isNull);
    });

    test('mengembalikan nama toko yang dirapikan untuk nama valid', () {
      expect(storeLabelFor('kttl'), 'kttl');
      expect(storeLabelFor('  kttl  '), 'kttl');
      expect(storeLabelFor('Dapur Beku Bu Sari'), 'Dapur Beku Bu Sari');
    });

    test('mempertahankan nama hingga 300 karakter setelah trim', () {
      final longName = 'A' * 300;
      final result = storeLabelFor('  $longName  ');
      expect(result, longName);
      expect(result!.length, 300);
    });
  });

  group('headerSemanticsLabel', () {
    test('menyertakan toko saat storeLabel ada', () {
      expect(
        headerSemanticsLabel(
          storeLabel: 'kttl',
          dateLabel: 'Sabtu, 19 Desember',
        ),
        'Dapur Beku, toko kttl, Sabtu, 19 Desember',
      );
    });

    test('menghilangkan bagian toko saat storeLabel null', () {
      expect(
        headerSemanticsLabel(
          storeLabel: null,
          dateLabel: 'Sabtu, 19 Desember',
        ),
        'Dapur Beku, Sabtu, 19 Desember',
      );
    });
  });
}
