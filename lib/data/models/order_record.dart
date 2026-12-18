enum PaymentMethod {
  cash,
  transfer;

  String get dbValue => switch (this) {
    PaymentMethod.cash => 'cash',
    PaymentMethod.transfer => 'transfer',
  };

  String get label => switch (this) {
    PaymentMethod.cash => 'Cash',
    PaymentMethod.transfer => 'Transfer',
  };

  static PaymentMethod fromString(String? raw) {
    if (raw != null && raw.trim().toLowerCase() == 'cash') {
      return PaymentMethod.cash;
    }
    return PaymentMethod.transfer;
  }
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.nama,
    required this.qty,
    required this.hargaSatuan,
    required this.subtotal,
  });

  final String productId;
  final String nama;
  final int qty;
  final int hargaSatuan;
  final int subtotal;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['product_id'] as String? ?? '',
      nama: map['nama'] as String? ?? '',
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      hargaSatuan: (map['harga_satuan'] as num?)?.toInt() ?? 0,
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
    );
  }

  String get shortLabel => '${qty}x $nama';
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.orderCode,
    required this.customerPhone,
    required this.customerName,
    required this.items,
    required this.totalAmount,
    required this.deliveryMethod,
    required this.deliveryNotes,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.paymentStatus,
    required this.fulfillmentStatus,
    required this.createdAt,
    this.paymentMethod = PaymentMethod.transfer,
  });

  final String id;
  final String orderCode;
  final String customerPhone;
  final String customerName;
  final List<OrderItem> items;
  final int totalAmount;
  final String deliveryMethod;
  final String deliveryNotes;
  final DateTime scheduledDate;
  final String scheduledTime;
  final String paymentStatus;
  final String fulfillmentStatus;
  final DateTime createdAt;
  final PaymentMethod paymentMethod;

  String get itemsSummary => items.map((e) => e.shortLabel).join(', ');

  bool get isCash => paymentMethod == PaymentMethod.cash;
  bool get isPaid => paymentStatus.toLowerCase() == 'lunas';
  bool get isCashOnDelivery =>
      isCash && paymentStatus.toLowerCase() == 'bayar di tempat';
  bool get isConfirmed => isPaid || isCashOnDelivery;
  bool get isCancelled => paymentStatus.toLowerCase() == 'dibatalkan';

  /// Normalisasi status UI: Diproses / Dikemas -> 'Dikemas'
  String get normalizedStatus {
    final s = fulfillmentStatus.toLowerCase();
    if (s == 'selesai') return 'Selesai';
    if (s == 'siap kirim' || s == 'dikirim') return 'Siap Kirim';
    if (s == 'dibatalkan') return 'Dibatalkan';
    return 'Dikemas';
  }

  factory OrderRecord.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e)))
              .toList()
        : const <OrderItem>[];

    return OrderRecord(
      id: map['id'] as String? ?? '',
      orderCode: map['order_code'] as String? ?? '',
      customerPhone: map['customer_phone'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? 'Pelanggan WA',
      items: parsedItems,
      totalAmount: (map['total_amount'] as num?)?.toInt() ?? 0,
      deliveryMethod: map['delivery_method'] as String? ?? 'Ambil Sendiri',
      deliveryNotes: map['delivery_notes'] as String? ?? '',
      scheduledDate:
          DateTime.tryParse(map['scheduled_date']?.toString() ?? '') ??
          DateTime.now(),
      scheduledTime: map['scheduled_time'] as String? ?? '',
      paymentStatus: map['payment_status'] as String? ?? 'Menunggu Bayar',
      fulfillmentStatus: map['fulfillment_status'] as String? ?? 'Diproses',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      paymentMethod: PaymentMethod.fromString(
        map['payment_method']?.toString(),
      ),
    );
  }
}
