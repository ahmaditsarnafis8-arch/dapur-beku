import '../../data/models/product.dart';
import 'content_filter.dart';
import 'formatters.dart';

/// Ringkasan satu field produk yang berubah sebelum dan sesudah edit.
class ProductEditChange {
  const ProductEditChange({
    required this.fieldLabel,
    required this.before,
    required this.after,
  });

  final String fieldLabel;
  final String before;
  final String after;
}

/// Hasil validasi murni dan ringkasan perubahan form edit produk.
class ProductEditValidation {
  const ProductEditValidation({
    required this.sanitizedNama,
    required this.parsedHarga,
    required this.parsedStock,
    required this.namaError,
    required this.hargaError,
    required this.stockError,
    required this.hasChanges,
    required this.isExtremePriceChange,
    required this.extremePriceWarning,
    required this.changes,
  });

  final String sanitizedNama;
  final int? parsedHarga;
  final int? parsedStock;
  final String? namaError;
  final String? hargaError;
  final String? stockError;
  final bool hasChanges;
  final bool isExtremePriceChange;
  final String? extremePriceWarning;
  final List<ProductEditChange> changes;

  bool get isValid =>
      namaError == null && hargaError == null && stockError == null;

  bool get canSubmit => isValid && hasChanges;
}

/// Logika murni validasi dan ringkasan perubahan untuk edit produk.
abstract final class ProductEditValidator {
  static const int maxNameLength = 80;
  static const int maxStock = 999999;
  static const int maxPrice = 999999999;

  static ProductEditValidation validate({
    required Product product,
    required String rawNama,
    required String rawHarga,
    required String rawStock,
  }) {
    final sanitizedNama = ContentFilter.sanitizeText(rawNama);
    final String? namaError;
    if (sanitizedNama.isEmpty) {
      namaError = 'Nama produk wajib diisi.';
    } else if (sanitizedNama.length > maxNameLength) {
      namaError = 'Nama produk maksimal $maxNameLength karakter.';
    } else {
      namaError = ContentFilter.validateCustomerFacingText(sanitizedNama);
    }

    final trimmedHarga = rawHarga.trim();
    final parsedHarga = int.tryParse(trimmedHarga);
    final String? hargaError;
    if (trimmedHarga.isEmpty) {
      hargaError = 'Harga wajib diisi.';
    } else if (parsedHarga == null || parsedHarga <= 0) {
      hargaError = 'Harga harus lebih dari Rp.0.';
    } else if (parsedHarga > maxPrice) {
      hargaError = 'Harga maksimal ${formatRupiah(maxPrice)}.';
    } else {
      hargaError = null;
    }

    final trimmedStock = rawStock.trim();
    final parsedStock = int.tryParse(trimmedStock);
    final String? stockError;
    if (trimmedStock.isEmpty) {
      stockError = 'Stok wajib diisi.';
    } else if (parsedStock == null) {
      stockError = 'Stok tidak valid.';
    } else if (parsedStock < product.bookedStock) {
      stockError =
          'Stok minimal ${product.bookedStock} (sedang dipesan pembeli).';
    } else if (parsedStock > maxStock) {
      stockError = 'Stok maksimal 999.999.';
    } else {
      stockError = null;
    }

    final changes = <ProductEditChange>[];
    if (namaError == null && sanitizedNama != product.nama) {
      changes.add(
        ProductEditChange(
          fieldLabel: 'Nama',
          before: product.nama,
          after: sanitizedNama,
        ),
      );
    }
    if (hargaError == null &&
        parsedHarga != null &&
        parsedHarga != product.harga) {
      changes.add(
        ProductEditChange(
          fieldLabel: 'Harga',
          before: formatRupiah(product.harga),
          after: formatRupiah(parsedHarga),
        ),
      );
    }
    if (stockError == null &&
        parsedStock != null &&
        parsedStock != product.availableStock) {
      changes.add(
        ProductEditChange(
          fieldLabel: 'Stok',
          before: '${product.availableStock} ${product.satuan}',
          after: '$parsedStock ${product.satuan}',
        ),
      );
    }

    final hasChanges =
        sanitizedNama != product.nama ||
        parsedHarga != product.harga ||
        parsedStock != product.availableStock;

    var isExtremePriceChange = false;
    String? extremePriceWarning;
    if (hargaError == null &&
        parsedHarga != null &&
        product.harga > 0 &&
        parsedHarga != product.harga) {
      if (parsedHarga >= product.harga * 2) {
        isExtremePriceChange = true;
        extremePriceWarning =
            'Harga naik menjadi ${formatRupiah(parsedHarga)} (>= 2x harga lama ${formatRupiah(product.harga)}). Pastikan bukan salah ketik.';
      } else if (parsedHarga * 2 <= product.harga) {
        isExtremePriceChange = true;
        extremePriceWarning =
            'Harga turun menjadi ${formatRupiah(parsedHarga)} (<= 0,5x harga lama ${formatRupiah(product.harga)}). Pastikan bukan salah ketik.';
      }
    }

    return ProductEditValidation(
      sanitizedNama: sanitizedNama,
      parsedHarga: parsedHarga,
      parsedStock: parsedStock,
      namaError: namaError,
      hargaError: hargaError,
      stockError: stockError,
      hasChanges: hasChanges,
      isExtremePriceChange: isExtremePriceChange,
      extremePriceWarning: extremePriceWarning,
      changes: List.unmodifiable(changes),
    );
  }
}
