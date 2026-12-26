import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/data/models/hitl_approval.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/models/product.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/presentation/widgets/ai_assistive_button.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAiController extends AppController {
  _FakeAiController()
    : super(
        authRepo: AuthRepository(
          SupabaseClient(
            'https://x.local',
            'anon',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        ),
        repo: DapurBekuRepository(
          SupabaseClient(
            'https://x.local',
            'anon',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
        ),
      ) {
    isLoading = false;
    settings = SellerSettings.empty();
  }

  void setAlerts({
    int attentionCount = 0,
    int pendingCount = 0,
    int overstockCount = 0,
    bool overOrder = false,
  }) {
    final now = DateTime(2026, 12, 21);
    products = [
      for (var i = 0; i < attentionCount; i++)
        Product(
          id: 'low_$i',
          nama: 'Low $i',
          aliases: const [],
          harga: 10000,
          availableStock: 1,
          bookedStock: 0,
          minStock: 3,
          satuan: 'pack',
          updatedAt: now,
        ),
      for (var i = 0; i < overstockCount; i++)
        Product(
          id: 'over_$i',
          nama: 'Over $i',
          aliases: const [],
          harga: 10000,
          availableStock: 40,
          bookedStock: 0,
          minStock: 3,
          satuan: 'pack',
          updatedAt: now,
        ),
    ];
    approvals = [
      for (var i = 0; i < pendingCount; i++)
        HitlApproval(
          id: 'h_$i',
          orderId: 'o_$i',
          orderCode: 'ORD-$i',
          customerPhone: '628000',
          customerName: 'User $i',
          itemsSummary: '1x Item',
          expectedAmount: 10000,
          detectedAmount: 10000,
          statusCocok: 'Cocok',
          aiNotes: '',
          proofImageUrl: null,
          approvalStatus: 'Pending',
          rejectReason: '',
          createdAt: now,
        ),
    ];
    orders = [
      if (overOrder)
        for (var i = 0; i <= AppController.maxOverOrderLimit; i++)
          OrderRecord(
            id: 'ord_$i',
            orderCode: 'ORD-$i',
            customerPhone: '628000',
            customerName: 'Buyer $i',
            items: const [],
            totalAmount: 10000,
            deliveryMethod: 'Kurir',
            deliveryNotes: '',
            scheduledDate: now,
            scheduledTime: '${(8 + i % 12).toString().padLeft(2, '0')}:${(i * 3 % 60).toString().padLeft(2, '0')}',
            paymentStatus: 'Lunas',
            fulfillmentStatus: 'Diproses',
            createdAt: now,
          ),
    ];
    notifyListeners();
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AiBadgeTier', () {
    test('memetakan jumlah peringatan ke tier yang tepat', () {
      expect(AiBadgeTier.forCount(-1), AiBadgeTier.none);
      expect(AiBadgeTier.forCount(0), AiBadgeTier.none);
      expect(AiBadgeTier.forCount(1), AiBadgeTier.neutral);
      expect(AiBadgeTier.forCount(4), AiBadgeTier.neutral);
      expect(AiBadgeTier.forCount(5), AiBadgeTier.yellow);
      expect(AiBadgeTier.forCount(9), AiBadgeTier.yellow);
      expect(AiBadgeTier.forCount(10), AiBadgeTier.red);
      expect(AiBadgeTier.forCount(150), AiBadgeTier.red);
    });

    test('formatCount menampilkan 99+ saat lebih dari 99', () {
      expect(AiBadgeTier.formatCount(0), '');
      expect(AiBadgeTier.formatCount(1), '1');
      expect(AiBadgeTier.formatCount(99), '99');
      expect(AiBadgeTier.formatCount(100), '99+');
      expect(AiBadgeTier.formatCount(250), '99+');
    });

    test('semanticsValue menambahkan perlu segera untuk tier merah', () {
      expect(AiBadgeTier.semanticsValue(0), '0 saran');
      expect(AiBadgeTier.semanticsValue(3), '3 saran');
      expect(AiBadgeTier.semanticsValue(7), '7 saran');
      expect(AiBadgeTier.semanticsValue(10), '10 saran, perlu segera');
    });

    test('durasi siklus penuh dan setengah siklus sesuai spesifikasi', () {
      expect(AiBadgeTier.none.fullCycleDuration, isNull);
      expect(AiBadgeTier.none.halfCycleDuration, isNull);
      expect(
        AiBadgeTier.neutral.fullCycleDuration,
        const Duration(milliseconds: 2600),
      );
      expect(
        AiBadgeTier.yellow.fullCycleDuration,
        const Duration(milliseconds: 2200),
      );
      expect(
        AiBadgeTier.red.fullCycleDuration,
        const Duration(milliseconds: 1800),
      );
      expect(
        AiBadgeTier.neutral.halfCycleDuration,
        const Duration(milliseconds: 1300),
      );
      expect(
        AiBadgeTier.yellow.halfCycleDuration,
        const Duration(milliseconds: 1100),
      );
      expect(
        AiBadgeTier.red.halfCycleDuration,
        const Duration(milliseconds: 900),
      );
    });
  });

  group('AppController.aiAlertCount & AiAssistiveButton', () {
    test('aiAlertCount menghitung item individual sedangkan aiInsightCount kategori', () {
      final ctrl = _FakeAiController();
      ctrl.setAlerts(
        attentionCount: 4,
        pendingCount: 3,
        overstockCount: 2,
        overOrder: true,
      );

      expect(ctrl.aiInsightCount, 4);
      expect(ctrl.aiAlertCount, 10);
    });

    testWidgets(
      'transisi tier 0 -> 2 -> 6 -> 10 -> 105 -> 0 tanpa crash & disableAnimations statis',
      (tester) async {
        final ctrl = _FakeAiController();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: Scaffold(
              body: Center(
                child: AiAssistiveButton(
                  controller: ctrl,
                  onNavigateTab: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(Text), findsNothing);

        // 2 -> neutral
        ctrl.setAlerts(attentionCount: 2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('2'), findsOneWidget);

        // 6 -> yellow (beralih di tengah siklus)
        ctrl.setAlerts(attentionCount: 4, pendingCount: 2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('6'), findsOneWidget);

        // 10 -> red
        ctrl.setAlerts(
          attentionCount: 4,
          pendingCount: 3,
          overstockCount: 2,
          overOrder: true,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('10'), findsOneWidget);

        // 105 -> 99+
        ctrl.setAlerts(attentionCount: 105);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('99+'), findsOneWidget);

        // Cek Semantics value pada tier merah
        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'Asisten AI',
          ),
        );
        expect(semantics.properties.value, '105 saran, perlu segera');

        // 0 -> fade/scale out
        ctrl.setAlerts();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Mode disableAnimations: statis tanpa ticker berkedip
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Center(
                  child: AiAssistiveButton(
                    controller: ctrl,
                    onNavigateTab: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        ctrl.setAlerts(attentionCount: 7);
        await tester.pumpAndSettle();
        expect(find.text('7'), findsOneWidget);
      },
    );
  });
}
