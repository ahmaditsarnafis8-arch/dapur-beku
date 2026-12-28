import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dapur_beku/core/services/report_exporter.dart';
import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:dapur_beku/core/utils/sales_report.dart';
import 'package:dapur_beku/core/utils/sales_report_xlsx.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/presentation/screens/settings_screen.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:dapur_beku/state/theme_controller.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

OrderRecord _order({
  required String id,
  required String code,
  required DateTime createdAt,
  required int total,
  List<OrderItem> items = const [],
  PaymentMethod paymentMethod = PaymentMethod.transfer,
  String paymentStatus = 'Lunas',
  String fulfillmentStatus = 'Selesai',
  String customerName = 'Budi',
  String customerPhone = '6281234567890',
}) {
  return OrderRecord(
    id: id,
    orderCode: code,
    customerPhone: customerPhone,
    customerName: customerName,
    items: items,
    totalAmount: total,
    deliveryMethod: 'Kurir',
    deliveryNotes: '',
    scheduledDate: createdAt,
    scheduledTime: '10:00',
    paymentStatus: paymentStatus,
    fulfillmentStatus: fulfillmentStatus,
    createdAt: createdAt,
    paymentMethod: paymentMethod,
  );
}

class _FakeSettingsController extends AppController {
  _FakeSettingsController({
    required List<OrderRecord> initialOrders,
    String storeName = 'Dapur Beku Bu Sari',
  }) : super(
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
    orders = initialOrders;
    settings = SellerSettings.empty();
    settings = SellerSettings(
      id: 's1',
      storeName: storeName,
      paymentInstruction: '',
      waPhone: '',
      waPairingCode: '',
      waStatus: 'disconnected',
      aiMode: 'Otomatis',
      aiPersona: '',
      dailyOrderLimit: 10,
      stockAlertEnabled: true,
      overOrderAlertEnabled: true,
      bankName: 'BCA',
      bankAccountNumber: '',
      bankAccountHolder: '',
      staticQris: '',
      shopeepayToken: '',
      shopeepayStoreId: '',
    );
  }

  @override
  Future<void> refresh() async {}
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  group('SalesReportBuilder & zona waktu', () {
    test('hanya menghitung order isPaid dan bukan isCancelled', () {
      final dec1 = DateTime(2026, 12, 5, 10, 0);
      final orders = [
        _order(
          id: '1',
          code: 'ORD-1',
          createdAt: dec1,
          total: 50000,
          paymentMethod: PaymentMethod.transfer,
          paymentStatus: 'Lunas',
        ),
        _order(
          id: '2',
          code: 'ORD-2',
          createdAt: dec1,
          total: 30000,
          paymentMethod: PaymentMethod.cash,
          paymentStatus: 'Lunas',
        ),
        _order(
          id: '3',
          code: 'ORD-3',
          createdAt: dec1,
          total: 40000,
          paymentMethod: PaymentMethod.cash,
          paymentStatus: 'Bayar di Tempat',
        ),
        _order(
          id: '4',
          code: 'ORD-4',
          createdAt: dec1,
          total: 25000,
          paymentMethod: PaymentMethod.transfer,
          paymentStatus: 'Menunggu Bayar',
        ),
        _order(
          id: '5',
          code: 'ORD-5',
          createdAt: dec1,
          total: 99000,
          paymentMethod: PaymentMethod.transfer,
          paymentStatus: 'Dibatalkan',
        ),
      ];

      final report = SalesReportBuilder.build(
        storeName: 'Toko Es',
        orders: orders,
      );

      expect(report.totalOrders, 2);
      expect(report.totalRevenue, 80000);
      expect(report.cashCount, 1);
      expect(report.cashRevenue, 30000);
      expect(report.transferCount, 1);
      expect(report.transferRevenue, 50000);
      expect(report.monthlyRows, hasLength(1));
      expect(report.monthlyRows.first.key, (year: 2026, month: 12));
    });

    test(
      'order UTC dini hari lokal masuk ke bulan lokal yang sama di summary dan laporan',
      () {
        // 1 Des 01:00 waktu lokal -> saat UTC di WIB adalah 30 Nov 18:00Z.
        final localEarlyMorning = DateTime(2026, 12, 1, 1, 0);
        final utcEarlyMorning = localEarlyMorning.toUtc();

        final orders = [
          _order(
            id: 'utc-1',
            code: 'ORD-UTC',
            createdAt: utcEarlyMorning,
            total: 45000,
          ),
        ];

        final controller = _FakeSettingsController(initialOrders: orders);
        final decLabel = formatMonthYear(DateTime(2026, 12));

        expect(controller.monthlySalesSummary.keys, [decLabel]);
        expect(controller.monthlySalesSummary[decLabel]!.count, 1);
        expect(controller.monthlySalesSummary[decLabel]!.revenue, 45000);

        final report = SalesReportBuilder.build(
          storeName: controller.settings.storeName,
          orders: controller.orders,
          period: (year: 2026, month: 12),
        );
        expect(report.totalOrders, controller.monthlySalesSummary[decLabel]!.count);
        expect(
          report.totalRevenue,
          controller.monthlySalesSummary[decLabel]!.revenue,
        );
      },
    );

    test('angka monthlySalesSummary di layar identik dengan laporan semua & per bulan', () {
      final orders = [
        _order(
          id: 'a1',
          code: 'ORD-A1',
          createdAt: DateTime(2026, 12, 10, 9, 0),
          total: 50000,
          paymentMethod: PaymentMethod.transfer,
          items: const [
            OrderItem(
              productId: 'p1',
              nama: 'Dimsum Ayam',
              qty: 2,
              hargaSatuan: 25000,
              subtotal: 50000,
            ),
          ],
        ),
        _order(
          id: 'a2',
          code: 'ORD-A2',
          createdAt: DateTime(2026, 12, 12, 15, 0),
          total: 25000,
          paymentMethod: PaymentMethod.cash,
          items: const [
            OrderItem(
              productId: 'p1',
              nama: 'Dimsum Ayam',
              qty: 1,
              hargaSatuan: 25000,
              subtotal: 25000,
            ),
          ],
        ),
        _order(
          id: 'b1',
          code: 'ORD-B1',
          createdAt: DateTime(2026, 11, 20, 14, 0),
          total: 40000,
          paymentMethod: PaymentMethod.transfer,
          items: const [
            OrderItem(
              productId: 'p2',
              nama: 'Nugget Homemade',
              qty: 2,
              hargaSatuan: 20000,
              subtotal: 40000,
            ),
          ],
        ),
      ];

      final controller = _FakeSettingsController(initialOrders: orders);
      final summary = controller.monthlySalesSummary;

      final allReport = SalesReportBuilder.build(
        storeName: controller.settings.storeName,
        orders: controller.orders,
      );

      expect(allReport.monthlyRows, hasLength(summary.length));
      for (final bucket in allReport.monthlyRows) {
        final uiEntry = summary[bucket.monthLabel]!;
        expect(bucket.orderCount, uiEntry.count);
        expect(bucket.totalRevenue, uiEntry.revenue);
      }
      expect(
        allReport.totalOrders,
        summary.values.fold<int>(0, (s, e) => s + e.count),
      );
      expect(
        allReport.totalRevenue,
        summary.values.fold<int>(0, (s, e) => s + e.revenue),
      );

      final novReport = SalesReportBuilder.build(
        storeName: controller.settings.storeName,
        orders: controller.orders,
        period: (year: 2026, month: 11),
      );
      final novSummary = summary[formatMonthYear(DateTime(2026, 11))]!;
      expect(novReport.totalOrders, novSummary.count);
      expect(novReport.totalRevenue, novSummary.revenue);
      expect(allReport.productRows.first.productName, 'Dimsum Ayam');
      expect(allReport.productRows.first.qtySold, 3);
      expect(allReport.productRows.first.revenue, 75000);
    });

    test('nama file disanitasi untuk periode bulan dan semua', () {
      expect(
        buildSalesReportFileName(
          storeName: 'Dapur Beku Bu Sari!! @#',
          period: (year: 2026, month: 3),
        ),
        'laporan-penjualan_dapur-beku-bu-sari_2026-03.xlsx',
      );
      expect(
        buildSalesReportFileName(storeName: '   ', period: null),
        'laporan-penjualan_dapur-beku_semua.xlsx',
      );
    });
  });

  group('SalesReportXlsxWriter', () {
    test('menghasilkan 3 sheet, angka numerik, formula SUM, freeze pane, dan tanpa nomor HP', () {
      final orders = [
        _order(
          id: 'o1',
          code: 'ORD-001',
          createdAt: DateTime(2026, 12, 10, 8, 30),
          total: 70000,
          customerName: 'Sari',
          customerPhone: '628999888777',
          paymentMethod: PaymentMethod.transfer,
          items: const [
            OrderItem(
              productId: 'p1',
              nama: 'Dimsum Ayam',
              qty: 2,
              hargaSatuan: 25000,
              subtotal: 50000,
            ),
            OrderItem(
              productId: 'p2',
              nama: 'Cireng Rujak',
              qty: 1,
              hargaSatuan: 20000,
              subtotal: 20000,
            ),
          ],
        ),
      ];

      final report = SalesReportBuilder.build(
        storeName: 'Dapur Beku Bu Sari',
        orders: orders,
        period: (year: 2026, month: 12),
        generatedAt: DateTime(2026, 12, 21, 10, 0),
      );

      final bytes = SalesReportXlsxWriter.encode(report);
      final decoded = Excel.decodeBytes(bytes);

      expect(decoded.sheets.keys, containsAll(['Ringkasan', 'Rincian Pesanan', 'Per Produk']));

      // Cek sheet Ringkasan: data baris index 6, total index 7 memakai SUM
      final summary = decoded.sheets['Ringkasan']!;
      expect(summary.cell(CellIndex.indexByString('B7')).value, const IntCellValue(1));
      expect(summary.cell(CellIndex.indexByString('G7')).value, const IntCellValue(70000));
      expect(
        summary.cell(CellIndex.indexByString('G8')).value,
        const FormulaCellValue('SUM(G7:G7)'),
      );

      // Cek sheet Rincian Order: header + 1 order + total formula SUM, tanpa kolom HP
      final orderSheet = decoded.sheets['Rincian Pesanan']!;
      expect(
        orderSheet.cell(CellIndex.indexByString('A1')).value.toString(),
        contains('Kode Pesanan'),
      );
      expect(orderSheet.cell(CellIndex.indexByString('H2')).value, const IntCellValue(70000));
      expect(
        orderSheet.cell(CellIndex.indexByString('H3')).value,
        const FormulaCellValue('SUM(H2:H2)'),
      );

      // Cek sheet Per Produk: total qty & omzet memakai SUM
      final prodSheet = decoded.sheets['Per Produk']!;
      expect(prodSheet.cell(CellIndex.indexByString('B2')).value, const IntCellValue(2));
      expect(prodSheet.cell(CellIndex.indexByString('C2')).value, const IntCellValue(50000));
      expect(
        prodSheet.cell(CellIndex.indexByString('B4')).value,
        const FormulaCellValue('SUM(B2:B3)'),
      );
      expect(
        prodSheet.cell(CellIndex.indexByString('C4')).value,
        const FormulaCellValue('SUM(C2:C3)'),
      );

      // Verifikasi XML: tidak ada nomor telepon, ada freeze pane dan applyFont
      final archive = ZipDecoder().decodeBytes(bytes);
      var foundFreezePane = false;
      var foundApplyFont = false;
      for (final f in archive.files) {
        if (!f.isFile) continue;
        final text = utf8.decode(f.content as List<int>, allowMalformed: true);
        expect(text.contains('628999888777'), isFalse);
        if (f.name.startsWith('xl/worksheets/sheet') &&
            text.contains('state="frozen"')) {
          foundFreezePane = true;
        }
        if (f.name == 'xl/styles.xml' && text.contains('applyFont="1"')) {
          foundApplyFont = true;
        }
      }
      expect(foundFreezePane, isTrue);
      expect(foundApplyFont, isTrue);
    });
  });

  group('SettingsScreen Riwayat Penjualan Bulanan UI', () {
    testWidgets('tombol Unduh Semua nonaktif saat data kosong di light & dark', (
      tester,
    ) async {
      final controller = _FakeSettingsController(initialOrders: const []);
      final themeController = ThemeController();

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            home: Scaffold(
              body: SettingsScreen(
                controller: controller,
                themeController: themeController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final btn = find.widgetWithText(TextButton, 'Unduh Semua');
        await tester.scrollUntilVisible(
          btn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.widget<TextButton>(btn).onPressed, isNull);
        expect(find.text('Belum ada transaksi lunas'), findsOneWidget);
      }
    });

    testWidgets('unduh per bulan dan semua menampilkan loading & snackbar', (
      tester,
    ) async {
      final controller = _FakeSettingsController(
        initialOrders: [
          _order(
            id: '1',
            code: 'ORD-101',
            createdAt: DateTime(2026, 12, 10, 12, 0),
            total: 60000,
          ),
        ],
      );
      final themeController = ThemeController();
      Completer<ReportExportOutcome>? completer;
      String? exportedFileName;
      Uint8List? exportedBytes;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SettingsScreen(
              controller: controller,
              themeController: themeController,
              reportExporter: ({
                required bytes,
                required fileName,
                sharePositionOrigin,
              }) {
                exportedFileName = fileName;
                exportedBytes = bytes;
                return completer!.future;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final unduhSemua = find.widgetWithText(TextButton, 'Unduh Semua');
      await tester.scrollUntilVisible(
        unduhSemua,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      // Unduh per bulan
      completer = Completer<ReportExportOutcome>();
      final rowBtn = find.byTooltip(
        'Unduh laporan ${formatMonthYear(DateTime(2026, 12))}',
      );
      await tester.ensureVisible(rowBtn);
      await tester.tap(rowBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<TextButton>(unduhSemua).onPressed, isNull);

      completer.complete(ReportExportOutcome.exported);
      await tester.pumpAndSettle();

      expect(
        exportedFileName,
        'laporan-penjualan_dapur-beku-bu-sari_2026-12.xlsx',
      );
      expect(exportedBytes, isNotEmpty);
      expect(
        find.text(
          'Laporan laporan-penjualan_dapur-beku-bu-sari_2026-12.xlsx berhasil disiapkan.',
        ),
        findsOneWidget,
      );

      // Tutup snackbar lalu uji gagal pada Unduh Semua
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      completer = Completer<ReportExportOutcome>();
      await tester.tap(unduhSemua);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('Menyiapkan...'), findsOneWidget);

      completer.completeError(Exception('disk full'));
      await tester.pumpAndSettle();
      expect(find.text('Gagal menyiapkan laporan penjualan.'), findsOneWidget);
    });
  });
}
