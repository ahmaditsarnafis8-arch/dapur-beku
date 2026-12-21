import 'dart:async';

import 'package:dapur_beku/core/theme/app_theme.dart';
import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:dapur_beku/data/models/product.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/presentation/screens/stok_screen.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAppController extends AppController {
  _FakeAppController({List<Product>? initialProducts})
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
    products =
        initialProducts ??
        [
          Product(
            id: 'p1',
            nama: 'Dimsum Ayam',
            aliases: const [],
            harga: 20000,
            availableStock: 10,
            bookedStock: 2,
            minStock: 3,
            satuan: 'pack',
            updatedAt: DateTime(2026, 12, 20),
          ),
        ];
  }

  String? lastUpdatedId;
  String? lastUpdatedNama;
  int? lastUpdatedHarga;
  int? lastUpdatedStock;
  Completer<String?>? updateCompleter;
  int adjustCalls = 0;
  int deleteCalls = 0;

  @override
  Future<void> refresh() async {}

  @override
  Future<String?> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int availableStock,
  }) async {
    lastUpdatedId = id;
    lastUpdatedNama = nama;
    lastUpdatedHarga = harga;
    lastUpdatedStock = availableStock;
    if (updateCompleter != null) {
      return updateCompleter!.future;
    }
    products = products
        .map(
          (p) => p.id == id
              ? Product(
                  id: p.id,
                  nama: nama,
                  aliases: p.aliases,
                  harga: harga,
                  availableStock: availableStock,
                  bookedStock: p.bookedStock,
                  minStock: p.minStock,
                  satuan: p.satuan,
                  updatedAt: DateTime(2026, 12, 21),
                )
              : p,
        )
        .toList();
    notifyListeners();
    return null;
  }

  @override
  Future<String?> adjustStock(String productId, int delta) async {
    adjustCalls++;
    return null;
  }

  @override
  Future<String?> deleteProduct(Product product) async {
    deleteCalls++;
    return null;
  }
}

Widget _wrapScreen(
  _FakeAppController controller, {
  ThemeMode mode = ThemeMode.light,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: mode,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: Scaffold(body: StokScreen(controller: controller)),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  group('StokScreen Item 1', () {
    testWidgets('menampilkan judul Stok tanpa subtitle lama di light & dark', (
      tester,
    ) async {
      final controller = _FakeAppController();

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(_wrapScreen(controller, mode: mode));
        await tester.pumpAndSettle();

        expect(find.text('Stok'), findsOneWidget);
        expect(find.text('Stok Freezer'), findsNothing);
        expect(
          find.text('Ketuk + atau − untuk ubah jumlah stok'),
          findsNothing,
        );
        expect(find.text('Menu'), findsOneWidget);
      }
    });

    testWidgets(
      'ketuk produk membuka popup tengah, edit produk validasi & simpan',
      (tester) async {
        final controller = _FakeAppController();
        await tester.pumpWidget(_wrapScreen(controller, mode: ThemeMode.dark));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();

        // Popup tengah dengan aksi lengkap
        expect(find.byType(Dialog), findsOneWidget);
        expect(
          find.text('${formatRupiah(20000)}/pack • Stok 10 • Dipesan 2'),
          findsOneWidget,
        );
        expect(find.text('Edit Produk'), findsOneWidget);
        expect(find.text('Kosongkan Stok (0)'), findsOneWidget);
        expect(find.text('Hapus Menu Permanen'), findsOneWidget);
        expect(find.text('Tutup'), findsOneWidget);

        // Masuk mode edit
        await tester.tap(find.text('Edit Produk'));
        await tester.pumpAndSettle();

        // Tanpa perubahan, tombol Simpan nonaktif
        final simpanFinder = find.widgetWithText(FilledButton, 'Simpan');
        expect(tester.widget<FilledButton>(simpanFinder).onPressed, isNull);
        expect(
          find.text('Sedang dipesan 2, stok tidak boleh lebih kecil'),
          findsOneWidget,
        );

        // Isi stok di bawah bookedStock -> error & tombol tetap nonaktif
        final stockField = find.widgetWithText(TextField, '10');
        await tester.enterText(stockField, '1');
        await tester.pump();
        expect(
          find.text('Stok minimal 2 (sedang dipesan pembeli).'),
          findsOneWidget,
        );
        expect(tester.widget<FilledButton>(simpanFinder).onPressed, isNull);

        // Ubah ke nilai valid -> ringkasan perubahan muncul & Simpan aktif
        await tester.enterText(
          find.widgetWithText(TextField, 'Dimsum Ayam'),
          'Dimsum Udang',
        );
        await tester.enterText(
          find.widgetWithText(TextField, '20000'),
          '25000',
        );
        await tester.enterText(find.widgetWithText(TextField, '1'), '12');
        await tester.pump();

        expect(find.text('Pratinjau: ${formatRupiah(25000)}/pack'), findsOneWidget);
        expect(find.text('Ringkasan Perubahan'), findsOneWidget);
        expect(
          find.text('Nama: Dimsum Ayam → Dimsum Udang'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Harga: ${formatRupiah(20000)} → ${formatRupiah(25000)}',
          ),
          findsOneWidget,
        );
        expect(find.text('Stok: 10 pack → 12 pack'), findsOneWidget);
        expect(tester.widget<FilledButton>(simpanFinder).onPressed, isNotNull);

        await tester.tap(simpanFinder);
        await tester.pumpAndSettle();

        expect(controller.lastUpdatedId, 'p1');
        expect(controller.lastUpdatedNama, 'Dimsum Udang');
        expect(controller.lastUpdatedHarga, 25000);
        expect(controller.lastUpdatedStock, 12);
        expect(find.byType(Dialog), findsNothing);
      },
    );

    testWidgets(
      'perubahan harga ekstrem >= 2x menampilkan peringatan & konfirmasi tambahan',
      (tester) async {
        final controller = _FakeAppController();
        await tester.pumpWidget(
          _wrapScreen(controller, disableAnimations: true),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Produk'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, '20000'),
          '40000',
        );
        await tester.pump();

        expect(find.byIcon(Icons.warning_amber_rounded), findsWidgets);
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
        await tester.pumpAndSettle();

        // Masih di dalam dialog yang sama, sekarang mode konfirmasi tambahan
        expect(find.text('Konfirmasi Perubahan Harga'), findsOneWidget);
        expect(controller.lastUpdatedId, isNull);

        await tester.tap(find.text('Ya, Simpan'));
        await tester.pumpAndSettle();

        expect(controller.lastUpdatedHarga, 40000);
        expect(find.byType(Dialog), findsNothing);
      },
    );

    testWidgets(
      'loading saat menyimpan mencegah double-tap & tap luar tutup saat idle',
      (tester) async {
        final controller = _FakeAppController()
          ..updateCompleter = Completer<String?>();
        await tester.pumpWidget(_wrapScreen(controller));
        await tester.pumpAndSettle();

        // Tap luar untuk menutup popup aksi
        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);

        // Buka lagi -> edit -> simpan (loading aktif)
        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Produk'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Dimsum Ayam'),
          'Dimsum Spesial',
        );
        await tester.pumpAndSettle();

        final simpanBtn = find.widgetWithText(FilledButton, 'Simpan');
        await tester.ensureVisible(simpanBtn);
        await tester.tap(simpanBtn);
        await tester.pump();

        // Sedang loading: tombol nonaktif, barrier tidak menutup dialog
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pump();
        expect(find.byType(Dialog), findsOneWidget);

        controller.updateCompleter!.complete(null);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      },
    );

    testWidgets(
      'kosongkan stok, hapus konfirmasi, dan aman di layar kecil dengan keyboard',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final controller = _FakeAppController();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(body: StokScreen(controller: controller)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();

        // Uji kosongkan stok
        await tester.tap(find.text('Kosongkan Stok (0)'));
        await tester.pumpAndSettle();
        expect(controller.adjustCalls, 1);

        // Tutup snackbar sebelum ketuk ulang di layar sempit
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Uji hapus permanen + konfirmasi
        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus Menu Permanen'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus Menu?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();
        expect(controller.deleteCalls, 1);

        // Uji form edit aman saat keyboard muncul di layar kecil (320x568)
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dimsum Ayam'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit Produk'));
        await tester.pumpAndSettle();

        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        final simpanBtn = find.widgetWithText(FilledButton, 'Simpan');
        await tester.ensureVisible(simpanBtn);
        expect(simpanBtn, findsOneWidget);
        tester.view.resetViewInsets();
      },
    );
  });
}
