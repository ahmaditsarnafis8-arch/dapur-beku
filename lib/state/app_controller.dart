import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/notification_service.dart';
import '../core/utils/content_filter.dart';
import '../core/utils/error_message.dart';
import '../core/utils/formatters.dart';
import '../core/utils/sales_report.dart';
import '../data/models/hitl_approval.dart';
import '../data/models/order_record.dart';
import '../data/models/product.dart';
import '../data/models/restock_alert.dart';
import '../data/models/seller_settings.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/dapur_beku_repository.dart';

class AppController extends ChangeNotifier {
  AppController({required this.authRepo, required this.repo});

  final AuthRepository authRepo;
  final DapurBekuRepository repo;

  bool isLoading = true;
  String? errorMessage;

  List<Product> products = const [];
  List<OrderRecord> orders = const [];
  List<HitlApproval> approvals = const [];
  List<RestockAlert> restockAlerts = const [];
  SellerSettings settings = SellerSettings.empty();
  SellerProfile? profile;

  RealtimeChannel? _channel;
  Timer? _debounce;
  bool _hasInitialSnapshot = false;
  final Map<String, ({String paymentStatus, String fulfillmentStatus})>
  _knownOrderStates = {};

  // --- Computed metrics untuk Beranda, Order, & AssistiveTouch AI ---

  List<Product> get attentionProducts =>
      products.where((p) => p.status != StockStatus.aman).toList()
        ..sort((a, b) => a.readyStock.compareTo(b.readyStock));

  List<Product> get overstockProducts => products
      .where((p) => p.readyStock >= p.minStock * 4 && p.readyStock >= 15)
      .toList();

  List<HitlApproval> get pendingApprovals =>
      approvals.where((a) => a.isPending).toList();

  List<OrderRecord> get activeOrders =>
      orders.where((o) => !o.isCancelled).toList();

  List<OrderRecord> get todayDeliveries {
    final now = DateTime.now();
    return activeOrders
        .where(
          (o) =>
              o.isConfirmed &&
              isSameDay(o.scheduledDate, now) &&
              o.normalizedStatus != 'Selesai',
        )
        .toList();
  }

  int get totalRevenue => activeOrders
      .where((o) => o.isPaid)
      .fold<int>(0, (sum, o) => sum + o.totalAmount);

  static const int maxOverOrderLimit = 15;

  int get effectiveDailyOrderLimit => maxOverOrderLimit;

  int get toPackCount =>
      activeOrders.where((o) => o.normalizedStatus == 'Dikemas').length;

  bool get isOverOrder =>
      settings.overOrderAlertEnabled && toPackCount > maxOverOrderLimit;

  /// Semua pesanan aktif yang harus masuk ke Jadwal Kirim:
  /// pesanan sudah terkonfirmasi atau pesanan wajib diantar yang belum selesai.
  List<OrderRecord> get scheduledDeliveries {
    final list = activeOrders
        .where(
          (o) =>
              o.normalizedStatus != 'Selesai' &&
              (o.isConfirmed || o.isDeliveryOrder),
        )
        .toList();
    list.sort((a, b) {
      final da = a.scheduledDateTime ?? a.scheduledDate;
      final db = b.scheduledDateTime ?? b.scheduledDate;
      return da.compareTo(db);
    });
    return list;
  }

  /// Kelompok jadwal antar yang bertabrakan (2+ order pada tanggal & jam sama).
  List<
    ({
      String key,
      DateTime date,
      String timeLabel,
      List<OrderRecord> orders,
    })
  >
  get conflictingScheduleGroups {
    final grouped = <String, List<OrderRecord>>{};
    for (final o in scheduledDeliveries) {
      final key = o.scheduleConflictKey;
      if (key == null) continue;
      grouped.putIfAbsent(key, () => []).add(o);
    }
    final result =
        <
          ({
            String key,
            DateTime date,
            String timeLabel,
            List<OrderRecord> orders,
          })
        >[];
    for (final entry in grouped.entries) {
      if (entry.value.length < 2) continue;
      final sample = entry.value.first;
      result.add((
        key: entry.key,
        date: sample.scheduledDate,
        timeLabel: sample.formattedScheduledTime,
        orders: entry.value,
      ));
    }
    result.sort((a, b) => a.key.compareTo(b.key));
    return result;
  }

  int get jadwalKirimCount => scheduledDeliveries.length;
  int get jadwalRestockCount => syncedRestockAlerts.length;
  int get jadwalTotalCount => jadwalKirimCount + jadwalRestockCount;

  /// Jumlah order baru masuk yang statusnya belum berubah (`Dikemas`).
  int get incomingOrderCount => toPackCount;

  int get aiInsightCount {
    var count = 0;
    if (isOverOrder) count++;
    if (attentionProducts.isNotEmpty) count++;
    if (pendingApprovals.isNotEmpty) count++;
    if (conflictingScheduleGroups.isNotEmpty) count++;
    if (overstockProducts.isNotEmpty) count++;
    return count;
  }

  /// Jumlah total peringatan aktif untuk badge angka AssistiveTouch AI.
  int get aiAlertCount =>
      attentionProducts.length +
      pendingApprovals.length +
      overstockProducts.length +
      conflictingScheduleGroups.length +
      (isOverOrder ? 1 : 0);

  OrderRecord? orderById(String orderId) {
    for (final o in orders) {
      if (o.id == orderId) return o;
    }
    return null;
  }

  HitlApproval? pendingApprovalForOrder(String orderId) {
    for (final a in pendingApprovals) {
      if (a.orderId == orderId) return a;
    }
    return null;
  }

  HitlApproval? latestApprovalForOrder(String orderId) {
    for (final a in approvals) {
      if (a.orderId == orderId) return a;
    }
    return null;
  }

  /// Bucket penjualan bulanan berbasis waktu lokal untuk Settings & ekspor laporan.
  List<MonthlySalesBucket> get monthlySalesBuckets =>
      groupPaidOrdersByMonth(orders);

  /// Ringkasan penjualan per bulan untuk tab Settings.
  Map<String, ({int count, int revenue})> get monthlySalesSummary {
    final map = <String, ({int count, int revenue})>{};
    for (final bucket in monthlySalesBuckets) {
      map[bucket.monthLabel] = (
        count: bucket.orderCount,
        revenue: bucket.totalRevenue,
      );
    }
    return map;
  }

  Future<void> start() async {
    await refresh();
    _channel ??= repo.subscribeAll(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 250), refresh);
    });
  }

  Future<void> refresh() async {
    try {
      final results = await Future.wait([
        repo.fetchProducts(),
        repo.fetchOrders(),
        repo.fetchApprovals(),
        repo.fetchRestockAlerts(),
        repo.fetchSettings(),
        authRepo.fetchProfile(),
      ]);
      products = results[0] as List<Product>;
      final nextOrders = results[1] as List<OrderRecord>;
      approvals = results[2] as List<HitlApproval>;
      restockAlerts = results[3] as List<RestockAlert>;
      settings = results[4] as SellerSettings;
      profile = results[5] as SellerProfile?;
      _emitOrderNotifications(nextOrders);
      orders = nextOrders;
      errorMessage = null;
    } catch (e) {
      errorMessage = friendlyError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _emitOrderNotifications(List<OrderRecord> nextOrders) {
    if (!_hasInitialSnapshot) {
      for (final o in nextOrders) {
        _knownOrderStates[o.id] = (
          paymentStatus: o.paymentStatus,
          fulfillmentStatus: o.fulfillmentStatus,
        );
      }
      _hasInitialSnapshot = true;
      return;
    }

    for (final o in nextOrders) {
      final prev = _knownOrderStates[o.id];
      if (prev == null) {
        NotificationService.show(
          title: 'Pesanan Masuk ${o.orderCode}',
          body:
              '${o.customerName} (${o.paymentMethod.label}) • ${formatRupiah(o.totalAmount)}',
        );
      } else {
        if (prev.paymentStatus != o.paymentStatus && o.isPaid) {
          NotificationService.show(
            title: 'Pesanan ${o.orderCode} Diterima (Lunas)',
            body: '${o.customerName} • ${o.itemsSummary}',
          );
        }
        if (prev.fulfillmentStatus != o.fulfillmentStatus &&
            o.normalizedStatus == 'Selesai') {
          NotificationService.show(
            title: 'Pesanan ${o.orderCode} Selesai',
            body: 'Pesanan ${o.customerName} telah selesai diproses.',
          );
        }
      }
      _knownOrderStates[o.id] = (
        paymentStatus: o.paymentStatus,
        fulfillmentStatus: o.fulfillmentStatus,
      );
    }
  }

  Future<String?> adjustStock(String productId, int delta) async {
    try {
      await repo.adjustStock(productId, delta);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int availableStock,
  }) async {
    final cleanName = ContentFilter.sanitizeText(nama);
    if (cleanName.isEmpty) {
      return 'Nama produk wajib diisi.';
    }
    if (cleanName.length > 80) {
      return 'Nama produk maksimal 80 karakter.';
    }
    final filterErr = ContentFilter.validateCustomerFacingText(cleanName);
    if (filterErr != null) return filterErr;
    if (harga <= 0) {
      return 'Harga harus lebih dari Rp.0.';
    }
    if (availableStock < 0 || availableStock > 999999) {
      return 'Jumlah stok tidak valid.';
    }
    try {
      await repo.updateProduct(
        id: id,
        nama: cleanName,
        harga: harga,
        availableStock: availableStock,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> addProduct({
    required String nama,
    required int harga,
    required int availableStock,
    required int minStock,
    required String satuan,
  }) async {
    try {
      await repo.addProduct(
        nama: nama,
        harga: harga,
        availableStock: availableStock,
        minStock: minStock,
        satuan: satuan,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> deleteProduct(Product product) async {
    if (product.bookedStock > 0) {
      return 'Menu masih dipesan pembeli (${product.bookedStock} ${product.satuan}). Selesaikan atau batalkan pesanan dulu.';
    }
    try {
      await repo.deleteProduct(product.id);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> approveOrder(OrderRecord order) async {
    try {
      final approval = pendingApprovalForOrder(order.id);
      if (!order.isConfirmed) {
        await repo.approveOrderPayment(
          orderId: order.id,
          approvalId: approval?.id,
        );
      }
      await repo.updateOrderFulfillmentStatus(order.id, 'Siap Kirim');
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> approveHitlOnly(HitlApproval approval) async {
    try {
      await repo.approveOrderPayment(
        orderId: approval.orderId,
        approvalId: approval.id,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> rejectHitl(HitlApproval approval, String reason) async {
    try {
      await repo.rejectOrderPayment(approvalId: approval.id, reason: reason);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> advanceOrderStatus(String orderId, String nextStatus) async {
    try {
      await repo.updateOrderFulfillmentStatus(orderId, nextStatus);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Daftar restock tersinkronisasi antara tabel `restock_alerts` dan produk
  /// yang stoknya menipis/habis di navigasi Stok & AssistiveTouch AI.
  List<RestockAlert> get syncedRestockAlerts {
    final activeDbAlerts = restockAlerts.where((a) => !a.isResolved).toList();
    final coveredProductIds = {
      for (final a in activeDbAlerts)
        if (a.productId.isNotEmpty) a.productId,
    };

    final merged = <RestockAlert>[...activeDbAlerts];
    for (final p in attentionProducts) {
      if (coveredProductIds.contains(p.id)) continue;
      final isOut = p.status == StockStatus.habis;
      final targetStock = math.max(p.minStock * 2, p.minStock + 5);
      final recommendedQty = math.max(1, targetStock - p.readyStock);
      merged.add(
        RestockAlert(
          id: 'sync:${p.id}',
          productId: p.id,
          productName: p.nama,
          currentAvailable: p.readyStock,
          minStock: p.minStock,
          recommendedRestockQty: recommendedQty,
          aiReason: isOut
              ? 'Stok ${p.nama} sudah habis (0 ${p.satuan}). Segera isi ulang agar pesanan tidak tertunda.'
              : 'Stok ${p.nama} menipis (${p.readyStock} ${p.satuan}, minimum ${p.minStock} ${p.satuan}). Disarankan segera isi ulang.',
          isResolved: false,
          createdAt: p.updatedAt,
        ),
      );
    }

    merged.sort((a, b) => a.currentAvailable.compareTo(b.currentAvailable));
    return merged;
  }

  Future<String?> applyRestockAlert(String alertId) async {
    try {
      if (alertId.startsWith('sync:')) {
        final productId = alertId.substring(5);
        final matched = syncedRestockAlerts.where((a) => a.id == alertId);
        final qty = matched.isNotEmpty
            ? matched.first.recommendedRestockQty
            : 10;
        await repo.adjustStock(productId, qty);
      } else {
        await repo.applyRestockAlert(alertId);
      }
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> requestWaPairing(String rawPhone) async {
    try {
      await repo.requestWaPairing(rawPhone);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> requestWaDisconnect() async {
    try {
      await repo.requestWaDisconnect();
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateSettings(Map<String, dynamic> fields) async {
    try {
      await repo.updateSettings(fields);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updatePaymentMethods({
    bool? acceptCash,
    bool? acceptTransfer,
    bool? transferAutoApprove,
  }) async {
    final nextCash = acceptCash ?? settings.acceptCash;
    final nextTransfer = acceptTransfer ?? settings.acceptTransfer;
    if (!nextCash && !nextTransfer) {
      return 'Minimal satu metode pembayaran harus aktif.';
    }
    try {
      await repo.updateSettings({
        if (acceptCash != null) 'accept_cash': acceptCash,
        if (acceptTransfer != null) 'accept_transfer': acceptTransfer,
        if (transferAutoApprove != null)
          'transfer_auto_approve': transferAutoApprove,
      });
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateAiPersona(String rawPersona) async {
    final sanitized = ContentFilter.sanitizeText(rawPersona);
    final err = ContentFilter.validateAiPersona(sanitized);
    if (err != null) return err;
    try {
      await repo.updateSettings({'ai_persona': sanitized});
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updatePaymentSettings({
    required String bankName,
    required String bankAccountNumber,
    required String bankAccountHolder,
    required String paymentInstruction,
  }) async {
    final cleanInstruction = ContentFilter.sanitizeText(
      paymentInstruction,
      allowNewlines: true,
    );
    final err = ContentFilter.validateCustomerFacingText(cleanInstruction);
    if (err != null) return err;
    try {
      await repo.updateSettings({
        'bank_name': bankName.trim(),
        'bank_account_number': bankAccountNumber.trim(),
        'bank_account_holder': bankAccountHolder.trim(),
        'payment_instruction': cleanInstruction,
      });
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateProfile({
    String? ownerName,
    String? storeName,
    String? storePhone,
  }) async {
    if (storeName != null) {
      final err = ContentFilter.validateCustomerFacingText(storeName);
      if (err != null) return err;
    }
    try {
      await authRepo.updateProfile(
        ownerName: ownerName,
        storeName: storeName,
        storePhone: storePhone,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }
}
