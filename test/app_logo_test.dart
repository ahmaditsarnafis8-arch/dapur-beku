import 'package:dapur_beku/core/config/app_info.dart';
import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/presentation/widgets/about_sheet.dart';
import 'package:dapur_beku/presentation/widgets/ai_assistive_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Logo aplikasi (Item 5)', () {
    testWidgets('FrostLogoButton & About sheet memakai Image.asset di light & dark', (
      tester,
    ) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            home: const Scaffold(
              body: Center(
                child: FrostLogoButton(size: 40, borderRadius: 12),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final logoImg = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == AppInfo.logoAssetPath,
        );
        expect(logoImg, findsOneWidget);
        expect(find.byIcon(Icons.ac_unit), findsNothing);

        // Tap membuka About sheet dan hero juga memakai Image.asset
        await tester.tap(find.byType(FrostLogoButton));
        await tester.pumpAndSettle();

        expect(find.text(AppInfo.sheetTitle), findsOneWidget);
        expect(logoImg, findsNWidgets(2));
        expect(find.byIcon(Icons.ac_unit), findsNothing);

        // Tutup sheet untuk iterasi berikutnya
        Navigator.of(tester.element(find.text(AppInfo.sheetTitle))).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('FrostBotMark tetap memakai ikon salju Icons.ac_unit', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: Center(child: FrostBotMark())),
        ),
      );

      expect(find.byIcon(Icons.ac_unit), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    });
  });
}
