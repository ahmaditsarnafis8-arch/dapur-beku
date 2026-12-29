import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/presentation/screens/order_screen.dart';
import 'package:dapur_beku/presentation/widgets/auto_fit.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<MediaQueryData> pumpAt(
    WidgetTester tester,
    Size screen, {
    double textScale = 1.0,
    VoidCallback? onTap,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = screen;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    late MediaQueryData media;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AutoFit(child: child!),
        home: Builder(
          builder: (context) {
            media = MediaQuery.of(context);
            return Align(
              alignment: Alignment.bottomRight,
              child: GestureDetector(
                onTap: onTap,
                child: const SizedBox(
                  key: ValueKey('pojok'),
                  width: 40,
                  height: 40,
                  child: ColoredBox(color: Colors.red),
                ),
              ),
            );
          },
        ),
      ),
    );
    return media;
  }

  for (final width in [320.0, 360.0, 393.0, 412.0, 430.0]) {
    testWidgets('lebar $width memakai lebar rancangan yang sama', (
      tester,
    ) async {
      var taps = 0;
      final media = await pumpAt(
        tester,
        Size(width, width * 2),
        onTap: () => taps++,
      );
      expect(media.size.width, closeTo(AutoFit.designWidth, 0.01));

      // Konten tetap menempel ke tepi layar dan bisa disentuh di posisinya.
      final rect = tester.getRect(find.byKey(const ValueKey('pojok')));
      expect(rect.right, closeTo(width, 0.01));
      expect(rect.bottom, closeTo(width * 2, 0.01));
      await tester.tapAt(rect.center);
      expect(taps, 1);
    });
  }

  testWidgets('tablet tidak diskalakan', (tester) async {
    final media = await pumpAt(tester, const Size(800, 1280));
    expect(media.size, const Size(800, 1280));
  });

  testWidgets('huruf sistem besar dibatasi', (tester) async {
    final media = await pumpAt(tester, const Size(360, 780), textScale: 2.0);
    expect(media.textScaler.scale(10), closeTo(12, 0.01));
  });

  testWidgets('kartu pesanan dibangun sesuai scroll', (tester) async {
    SupabaseClient client() => SupabaseClient(
      'https://x.local',
      'anon',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final controller =
        AppController(
            authRepo: AuthRepository(client()),
            repo: DapurBekuRepository(client()),
          )
          ..isLoading = false
          ..orders = [
            for (var i = 0; i < 40; i++)
              OrderRecord(
                id: 'o$i',
                orderCode: 'DB-$i',
                customerPhone: '08',
                customerName: 'Pembeli $i',
                items: const [],
                totalAmount: 10000,
                deliveryMethod: 'Ambil Sendiri',
                deliveryNotes: '',
                scheduledDate: DateTime(2026, 12, 29),
                scheduledTime: '',
                paymentStatus: 'Lunas',
                fulfillmentStatus: 'Selesai',
                createdAt: DateTime(2026, 12, 29),
              ),
          ];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: OrderScreen(controller: controller)),
      ),
    );
    expect(find.text('Pembeli 0 (WA)'), findsOneWidget);
    expect(find.text('Pembeli 39 (WA)', skipOffstage: false), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Pembeli 39 (WA)'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pembeli 39 (WA)'), findsOneWidget);
  });
}
