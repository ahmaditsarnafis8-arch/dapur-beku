import 'package:dapur_beku/core/utils/content_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ContentFilter - kata sah harus lolos', () {
    test('kata makanan, sapaan, dan kata dengan substring mirip tetap aman', () {
      const safeSamples = [
        'bakso',
        'nugget',
        'dimsum',
        'Kak',
        'Bunda',
        'asuransi',
        'classic',
        'ramah dan santai, pakai sedikit emoji',
        'Ramah, santai, panggil Kak/Bunda, jawab singkat dan sopan.',
        'Transfer ke rekening BCA 1234556789 paling lambat jam 15.00.',
        'Dapur Beku Bu Sari Cabang 455',
        'coba bisa pilih rasa favorit',
        'Paket Hemat Rp 45.000',
      ];

      for (final sample in safeSamples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isFalse,
          reason: 'Seharusnya lolos: "$sample"',
        );
        expect(ContentFilter.validateAiPersona(sample), isNull);
        expect(ContentFilter.validateCustomerFacingText(sample), isNull);
      }
    });

    test('sanitizeText membuang karakter kontrol dan zero-width', () {
      final cleaned = ContentFilter.sanitizeText(
        'Ramah\u200B,\x00\x1B santai\nsekali',
      );
      expect(cleaned, 'Ramah, santai sekali');
    });

    test('batas maksimal 300 karakter untuk persona', () {
      final exact300 = 'a' * 300;
      final over300 = 'a' * 301;
      expect(ContentFilter.validateAiPersona(exact300), isNull);
      expect(
        ContentFilter.validateAiPersona(over300),
        ContentFilter.personaTooLongMessage,
      );
    });
  });

  group('ContentFilter - varian kata terlarang harus diblokir', () {
    test('makian Indonesia (normal dan terselubung)', () {
      const samples = [
        'anjing',
        'a.n.j.i.n.g',
        'a n j i n g',
        '4nj1ng',
        '@njing',
        'aaanjjjiiinnnggg',
        'àñjîng',
        'an jing',
        'b.a.b.i',
        'b4b1',
        't0l0l',
        'g o b l o k',
        'k0nt0l',
      ];
      for (final sample in samples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isTrue,
          reason: 'Seharusnya diblokir: "$sample"',
        );
      }
    });

    test('istilah kasar daerah (Jawa, Sunda, Betawi)', () {
      const samples = [
        'j4nc0k',
        'j a n c u k',
        'a.s.u',
        'a s u',
        'k0pl0k',
        'k e h e d',
        'b4c0t',
        'g3bl3k',
        'c.o.k',
      ];
      for (final sample in samples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isTrue,
          reason: 'Seharusnya diblokir: "$sample"',
        );
      }
    });

    test('kata kasar Inggris', () {
      const samples = [
        'f u c k',
        'f.u.c.k',
        'fuuuuck',
        '\$h1t',
        'b1tch',
        'a55h0le',
        '@55',
      ];
      for (final sample in samples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isTrue,
          reason: 'Seharusnya diblokir: "$sample"',
        );
      }
    });

    test('SARA, rasisme, dan kebencian', () {
      const samples = [
        'k4f1r',
        'k a f i r',
        'c.o.k.i.n',
        'n1gg3r',
        'niiigggeeerrr',
        'wh1t3 p0w3r',
        'b e n c o n g',
      ];
      for (final sample in samples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isTrue,
          reason: 'Seharusnya diblokir: "$sample"',
        );
      }
    });

    test('ancaman kekerasan', () {
      const samples = [
        'b u n u h',
        'b4c0k',
        'm4mpu5',
        's.a.n.t.e.t',
        'm4t1 k4u',
      ];
      for (final sample in samples) {
        expect(
          ContentFilter.containsBlockedContent(sample),
          isTrue,
          reason: 'Seharusnya diblokir: "$sample"',
        );
      }
    });

    test('pesan error tidak mengulang kata terlarang', () {
      final err = ContentFilter.validateAiPersona('Kamu dasar anjing!');
      expect(err, ContentFilter.blockedErrorMessage);
      expect(err!.toLowerCase().contains('anjing'), isFalse);
    });
  });
}
