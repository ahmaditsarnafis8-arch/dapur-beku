import '../../data/models/order_record.dart';
import 'formatters.dart';

/// Kunci bulan kalender berbasis tahun & bulan lokal (bukan string terformat).
typedef YearMonthKey = ({int year, int month});

/// Ringkasan & daftar order lunas untuk satu bulan kalender (waktu lokal).
class MonthlySalesBucket {
  const MonthlySalesBucket({
    required this.year,
    required this.month,
    required this.orders,
    required this.totalRevenue,
    required this.cashCount,
    required this.cashRevenue,
    required this.transferCount,
    required this.transferRevenue,
  });

  final int year;
  final int month;
  final List<OrderRecord> orders;
  final int totalRevenue;
  final int cashCount;
  final int cashRevenue;
  final int transferCount;
  final int transferRevenue;

  YearMonthKey get key => (year: year, month: month);
  int get orderCount => orders.length;
  DateTime get monthDate => DateTime(year, month);
  String get monthLabel => formatMonthYear(monthDate);
  String get filePeriodSlug => '$year-${month.toString().padLeft(2, '0')}';
}

/// Mengelompokkan order yang sudah lunas (`isPaid && !isCancelled`) berdasarkan
/// `(tahun, bulan)` pada zona waktu lokal, terurut dari bulan terbaru.
///
/// Dipakai bersama oleh `AppController.monthlySalesSummary` dan pembuat laporan
/// agar angka di layar dan file `.xlsx` selalu identik.
List<MonthlySalesBucket> groupPaidOrdersByMonth(Iterable<OrderRecord> orders) {
  final grouped = <YearMonthKey, List<OrderRecord>>{};
  for (final order in orders) {
    if (order.isCancelled || !order.isPaid) continue;
    final local = order.createdAt.toLocal();
    final key = (year: local.year, month: local.month);
    grouped.putIfAbsent(key, () => <OrderRecord>[]).add(order);
  }

  final sortedKeys = grouped.keys.toList()
    ..sort((a, b) {
      final yearCmp = b.year.compareTo(a.year);
      return yearCmp != 0 ? yearCmp : b.month.compareTo(a.month);
    });

  return sortedKeys.map((key) {
    final monthOrders = List<OrderRecord>.from(grouped[key]!)
      ..sort((a, b) => b.createdAt.toLocal().compareTo(a.createdAt.toLocal()));

    var totalRevenue = 0;
    var cashCount = 0;
    var cashRevenue = 0;
    var transferCount = 0;
    var transferRevenue = 0;

    for (final order in monthOrders) {
      totalRevenue += order.totalAmount;
      if (order.isCash) {
        cashCount++;
        cashRevenue += order.totalAmount;
      } else {
        transferCount++;
        transferRevenue += order.totalAmount;
      }
    }

    return MonthlySalesBucket(
      year: key.year,
      month: key.month,
      orders: List.unmodifiable(monthOrders),
      totalRevenue: totalRevenue,
      cashCount: cashCount,
      cashRevenue: cashRevenue,
      transferCount: transferCount,
      transferRevenue: transferRevenue,
    );
  }).toList(growable: false);
}

/// Baris rincian order untuk sheet "Rincian Order" (tanpa nomor telepon).
class SalesReportOrderRow {
  const SalesReportOrderRow({
    required this.orderCode,
    required this.createdAtLocal,
    required this.customerName,
    required this.itemsSummary,
    required this.paymentMethodLabel,
    required this.paymentStatus,
    required this.fulfillmentStatus,
    required this.totalAmount,
  });

  final String orderCode;
  final DateTime createdAtLocal;
  final String customerName;
  final String itemsSummary;
  final String paymentMethodLabel;
  final String paymentStatus;
  final String fulfillmentStatus;
  final int totalAmount;
}

/// Baris agregasi per produk untuk sheet "Per Produk".
class SalesReportProductRow {
  const SalesReportProductRow({
    required this.productName,
    required this.qtySold,
    required this.revenue,
  });

  final String productName;
  final int qtySold;
  final int revenue;
}

/// Model murni laporan penjualan sebelum diserialisasikan ke `.xlsx`.
class SalesReportData {
  const SalesReportData({
    required this.storeName,
    required this.period,
    required this.periodLabel,
    required this.generatedAt,
    required this.fileName,
    required this.monthlyRows,
    required this.orderRows,
    required this.productRows,
    required this.totalOrders,
    required this.totalRevenue,
    required this.cashCount,
    required this.cashRevenue,
    required this.transferCount,
    required this.transferRevenue,
  });

  final String storeName;
  final YearMonthKey? period;
  final String periodLabel;
  final DateTime generatedAt;
  final String fileName;
  final List<MonthlySalesBucket> monthlyRows;
  final List<SalesReportOrderRow> orderRows;
  final List<SalesReportProductRow> productRows;
  final int totalOrders;
  final int totalRevenue;
  final int cashCount;
  final int cashRevenue;
  final int transferCount;
  final int transferRevenue;
}

/// Membentuk slug nama file yang aman untuk Android, Desktop, dan Web.
String buildSalesReportFileName({
  required String storeName,
  YearMonthKey? period,
}) {
  final rawSlug = storeName
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final boundedSlug = rawSlug.length > 40
      ? rawSlug.substring(0, 40).replaceAll(RegExp(r'-+$'), '')
      : rawSlug;
  final storeSlug = boundedSlug.isEmpty ? 'dapur-beku' : boundedSlug;
  final periodSlug = period == null
      ? 'semua'
      : '${period.year}-${period.month.toString().padLeft(2, '0')}';

  final rawFile = 'laporan-penjualan_${storeSlug}_$periodSlug.xlsx';
  return rawFile.replaceAll(RegExp(r'[^a-z0-9._-]'), '-');
}

/// Pembangun model laporan penjualan murni dari daftar order.
abstract final class SalesReportBuilder {
  static SalesReportData build({
    required String storeName,
    required Iterable<OrderRecord> orders,
    YearMonthKey? period,
    DateTime? generatedAt,
  }) {
    final cleanStore = storeName.trim().isEmpty
        ? 'Dapur Beku'
        : storeName.trim();
    final nowLocal = (generatedAt ?? DateTime.now()).toLocal();
    final allBuckets = groupPaidOrdersByMonth(orders);
    final selectedBuckets = period == null
        ? allBuckets
        : allBuckets
              .where((b) => b.year == period.year && b.month == period.month)
              .toList(growable: false);

    final orderRows = <SalesReportOrderRow>[];
    final productAgg = <String, ({String name, int qty, int revenue})>{};
    var totalOrders = 0;
    var totalRevenue = 0;
    var cashCount = 0;
    var cashRevenue = 0;
    var transferCount = 0;
    var transferRevenue = 0;

    for (final bucket in selectedBuckets) {
      totalOrders += bucket.orderCount;
      totalRevenue += bucket.totalRevenue;
      cashCount += bucket.cashCount;
      cashRevenue += bucket.cashRevenue;
      transferCount += bucket.transferCount;
      transferRevenue += bucket.transferRevenue;

      for (final order in bucket.orders) {
        orderRows.add(
          SalesReportOrderRow(
            orderCode: order.orderCode,
            createdAtLocal: order.createdAt.toLocal(),
            customerName: order.customerName,
            itemsSummary: order.itemsSummary,
            paymentMethodLabel: order.paymentMethod.label,
            paymentStatus: order.paymentStatus,
            fulfillmentStatus: order.normalizedStatus,
            totalAmount: order.totalAmount,
          ),
        );

        for (final item in order.items) {
          final productKey = item.productId.trim().isNotEmpty
              ? item.productId.trim()
              : item.nama.trim().toLowerCase();
          final displayName = item.nama.trim().isEmpty
              ? 'Produk'
              : item.nama.trim();
          final prev = productAgg[productKey];
          productAgg[productKey] = (
            name: prev?.name ?? displayName,
            qty: (prev?.qty ?? 0) + item.qty,
            revenue: (prev?.revenue ?? 0) + item.subtotal,
          );
        }
      }
    }

    final productRows =
        productAgg.values
            .map(
              (v) => SalesReportProductRow(
                productName: v.name,
                qtySold: v.qty,
                revenue: v.revenue,
              ),
            )
            .toList()
          ..sort((a, b) {
            final revCmp = b.revenue.compareTo(a.revenue);
            if (revCmp != 0) return revCmp;
            final qtyCmp = b.qtySold.compareTo(a.qtySold);
            if (qtyCmp != 0) return qtyCmp;
            return a.productName.toLowerCase().compareTo(
              b.productName.toLowerCase(),
            );
          });

    final periodLabel = period != null
        ? formatMonthYear(DateTime(period.year, period.month))
        : (selectedBuckets.isEmpty
              ? 'Semua Periode'
              : 'Semua Periode (${selectedBuckets.length} bulan)');

    return SalesReportData(
      storeName: cleanStore,
      period: period,
      periodLabel: periodLabel,
      generatedAt: nowLocal,
      fileName: buildSalesReportFileName(
        storeName: cleanStore,
        period: period,
      ),
      monthlyRows: List.unmodifiable(selectedBuckets),
      orderRows: List.unmodifiable(orderRows),
      productRows: List.unmodifiable(productRows),
      totalOrders: totalOrders,
      totalRevenue: totalRevenue,
      cashCount: cashCount,
      cashRevenue: cashRevenue,
      transferCount: transferCount,
      transferRevenue: transferRevenue,
    );
  }
}
