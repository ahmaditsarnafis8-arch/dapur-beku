import 'package:dapur_beku/core/config/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppInfo', () {
    test('features berisi empat entri dengan judul dan deskripsi valid', () {
      expect(AppInfo.features, hasLength(4));
      for (final feature in AppInfo.features) {
        expect(feature.title.trim(), isNotEmpty);
        expect(feature.subtitle.trim(), isNotEmpty);
        expect(feature.subtitle.length, lessThanOrEqualTo(100));
      }
    });

    test('deskripsi terdiri atas empat paragraf tidak kosong', () {
      expect(AppInfo.descriptionParagraphs, hasLength(4));
      for (final paragraph in AppInfo.descriptionParagraphs) {
        expect(paragraph.trim(), isNotEmpty);
      }
    });
  });
}
