import 'package:dapur_beku/core/theme/app_palette.dart';
import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/presentation/widgets/liquid_glass.dart';
import 'package:dapur_beku/presentation/widgets/payment_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> pumpBadge(
    WidgetTester tester, {
    required String text,
    required bool isMatch,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: Align(
                child: NominalStatusBadge(text: text, isMatch: isMatch),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('nominal cocok memakai liquid glass hijau', (tester) async {
    await pumpBadge(tester, text: 'Nominal cocok', isMatch: true);
    final glass = tester.widget<LiquidGlass>(find.byType(LiquidGlass));
    expect(glass.fillColors, contains(AppPalette.light.successContainer));
    expect(find.byIcon(Icons.verified_outlined), findsOneWidget);
  });

  testWidgets('nominal belum cocok merah dan teks panjang tidak overflow', (
    tester,
  ) async {
    await pumpBadge(
      tester,
      text: 'Nominal terbaca Rp 45.000, kurang Rp 5.000 dari total tagihan. ' * 2,
      isMatch: false,
    );
    final glass = tester.widget<LiquidGlass>(find.byType(LiquidGlass));
    expect(glass.fillColors, contains(AppPalette.light.errorContainer));
    expect(tester.takeException(), isNull);
  });

  testWidgets('latar kaca statis tanpa animasi berjalan', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const GlassBackdrop()),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
