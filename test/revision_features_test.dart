import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/models/product.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/presentation/screens/jadwal_screen.dart';
import 'package:dapur_beku/presentation/screens/stok_screen.dart';
import 'package:dapur_beku/presentation/widgets/ai_assistive_button.dart';
import 'package:dapur_beku/presentation/widgets/floating_glass_nav.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _TestController extends AppController {
  _TestController()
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

  @override
  Future<void> refresh() async {}
}

OrderRecord _makeOrder({
  required String id,
  required String code,
  String deliveryMethod = 'Antar Kurir',
  String scheduledTime = '14:00',
  DateTime? scheduledDate,
  PaymentMethod paymentMethod = PaymentMethod.cash,
  String paymentStatus = 'Bayar di Tempat',
  String fulfillmentStatus = 'Dikemas',
}) {
  return OrderRecord(
    id: id,
    orderCode: code,
    customerPhone: '08123',
    customerName: 'Budi $code',
    items: const [
      OrderItem(
        productId: 'p1',
        nama: 'Dimsum',
        qty: 2,
        hargaSatuan: 15000,
        subtotal: 30000,
      ),
    ],
    totalAmount: 30000,
    deliveryMethod: deliveryMethod,
    deliveryNotes: '',
    scheduledDate: scheduledDate ?? DateTime.now(),
    scheduledTime: scheduledTime,
    paymentStatus: paymentStatus,
    fulfillmentStatus: fulfillmentStatus,
    createdAt: DateTime.now(),
    paymentMethod: paymentMethod,
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  group('OrderRecord & AppController schedule/limit logic', () {
    test('isDeliveryOrder membedakan wajib diantar vs ambil sendiri', () {
      expect(_makeOrder(id: '1', code: 'A', deliveryMethod: 'Antar Kurir').isDeliveryOrder, isTrue);
      expect(_makeOrder(id: '2', code: 'B', deliveryMethod: 'Ambil Sendiri').isDeliveryOrder, isFalse);
      expect(_makeOrder(id: '3', code: 'C', deliveryMethod: 'Pickup di Toko').isDeliveryOrder, isFalse);
    });

    test('over order maksimal 15 order', () {
      final ctrl = _TestController();
      ctrl.orders = List.generate(
        15,
        (i) => _makeOrder(id: 'o$i', code: 'ORD$i', scheduledTime: '10:0$i'),
      );
      expect(ctrl.isOverOrder, isFalse);

      ctrl.orders = List.generate(
        16,
        (i) => _makeOrder(id: 'o$i', code: 'ORD$i', scheduledTime: '10:0$i'),
      );
      expect(ctrl.isOverOrder, isTrue);
    });

    test('conflictingScheduleGroups mendeteksi jadwal bertabrakan', () {
      final ctrl = _TestController();
      final day = DateTime(2026, 12, 26);
      ctrl.orders = [
        _makeOrder(id: '1', code: 'A1', scheduledDate: day, scheduledTime: '14:00'),
        _makeOrder(id: '2', code: 'A2', scheduledDate: day, scheduledTime: '14.00'),
        _makeOrder(id: '3', code: 'A3', scheduledDate: day, scheduledTime: '16:00'),
      ];
      expect(ctrl.conflictingScheduleGroups.length, 1);
      expect(ctrl.conflictingScheduleGroups.first.orders.length, 2);
      expect(ctrl.jadwalKirimCount, 3);
    });

    test('syncedRestockAlerts & jadwalTotalCount sinkron', () {
      final ctrl = _TestController();
      ctrl.products = [
        Product(
          id: 'p1',
          nama: 'Nugget',
          aliases: const [],
          harga: 20000,
          availableStock: 1,
          bookedStock: 0,
          minStock: 3,
          satuan: 'pack',
          updatedAt: DateTime(2026, 12, 25),
        ),
      ];
      ctrl.orders = [_makeOrder(id: '1', code: 'A1', paymentStatus: 'Menunggu Bayar')];
      expect(ctrl.jadwalRestockCount, 1);
      expect(ctrl.jadwalKirimCount, 1); // wajib diantar diteruskan ke jadwal kirim
      expect(ctrl.jadwalTotalCount, 2);
    });
  });

  group('UI revisi', () {
    testWidgets('AiAssistiveButton menampilkan empty state & section expandable', (
      tester,
    ) async {
      final ctrl = _TestController();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: AiAssistiveButton(controller: ctrl, onNavigateTab: (_) {}),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(AiAssistiveButton));
      await tester.pumpAndSettle();
      expect(
        find.text('Tidak ada yang perlu dilakukan untuk saat ini.'),
        findsOneWidget,
      );

      // Tutup dan tambahkan produk menipis + jadwal bertabrakan
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      ctrl.products = [
        Product(
          id: 'p1',
          nama: 'Cireng',
          aliases: const [],
          harga: 12000,
          availableStock: 0,
          bookedStock: 0,
          minStock: 2,
          satuan: 'pack',
          updatedAt: DateTime(2026, 12, 25),
        ),
      ];
      final day = DateTime(2026, 12, 26);
      ctrl.orders = [
        _makeOrder(id: '1', code: 'K1', scheduledDate: day, scheduledTime: '15:00'),
        _makeOrder(id: '2', code: 'K2', scheduledDate: day, scheduledTime: '15:00'),
      ];
      await tester.tap(find.byType(AiAssistiveButton));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Stok'), findsOneWidget);
      expect(find.text('Jadwal'), findsOneWidget);
      // Tombol aksi belum muncul sebelum di-expand
      expect(find.text('Isi Ulang'), findsNothing);
      await tester.tap(find.text('Stok'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Isi Ulang'), findsOneWidget);
    });

    testWidgets('FloatingGlassNav menampilkan badge merah jadwal saat > 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            bottomNavigationBar: FloatingGlassNav(
              currentIndex: 0,
              jadwalBadgeCount: 0,
              onSelect: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('5'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            bottomNavigationBar: FloatingGlassNav(
              currentIndex: 0,
              orderBadgeCount: 3,
              jadwalBadgeCount: 5,
              onSelect: (_) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('3'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('StokScreen Tambah Menu tampil di tengah dengan digits & pill satuan', (
      tester,
    ) async {
      final ctrl = _TestController();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: StokScreen(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      // Huruf ditolak pada Harga
      final priceField = find.widgetWithText(TextFormField, 'Harga (Rp)');
      await tester.enterText(priceField, '12abc34');
      expect(find.text('1234'), findsOneWidget);

      // Pilih satuan box mengisi otomatis field Satuan
      await tester.tap(find.text('box'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.widgetWithText(TextFormField, 'Satuan'))
            .controller!
            .text,
        'box',
      );
    });

    testWidgets('JadwalScreen menampilkan counter tab & label Wajib Diantar / COD', (
      tester,
    ) async {
      final ctrl = _TestController();
      ctrl.orders = [
        _makeOrder(
          id: '1',
          code: 'ORD-1',
          scheduledDate: DateTime.now().add(const Duration(hours: 2)),
          scheduledTime: '18:30',
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: JadwalScreen(controller: ctrl)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Diantar'), findsOneWidget);
      expect(find.text('COD • Tunai'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });
  });
}
