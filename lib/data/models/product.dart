enum StockStatus { habis, menipis, aman }

class Product {
  const Product({
    required this.id,
    required this.nama,
    required this.aliases,
    required this.harga,
    required this.availableStock,
    required this.bookedStock,
    required this.minStock,
    required this.satuan,
    required this.updatedAt,
  });

  final String id;
  final String nama;
  final List<String> aliases;
  final int harga;
  final int availableStock;
  final int bookedStock;
  final int minStock;
  final String satuan;
  final DateTime updatedAt;

  /// Rumus kontrak: stok_siap_jual = available_stock - booked_stock
  int get readyStock => (availableStock - bookedStock).clamp(0, 999999);

  StockStatus get status {
    if (readyStock <= 0) return StockStatus.habis;
    if (readyStock <= minStock) return StockStatus.menipis;
    return StockStatus.aman;
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    final rawAliases = map['aliases'];
    return Product(
      id: map['id'] as String? ?? '',
      nama: map['nama'] as String? ?? '',
      aliases: rawAliases is List
          ? rawAliases.map((e) => e.toString()).toList()
          : const [],
      harga: (map['harga'] as num?)?.toInt() ?? 0,
      availableStock: (map['available_stock'] as num?)?.toInt() ?? 0,
      bookedStock: (map['booked_stock'] as num?)?.toInt() ?? 0,
      minStock: (map['min_stock'] as num?)?.toInt() ?? 3,
      satuan: map['satuan'] as String? ?? 'pack',
      updatedAt:
          DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
