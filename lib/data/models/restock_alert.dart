class RestockAlert {
  const RestockAlert({
    required this.id,
    required this.productId,
    required this.productName,
    required this.currentAvailable,
    required this.minStock,
    required this.recommendedRestockQty,
    required this.aiReason,
    required this.isResolved,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String productName;
  final int currentAvailable;
  final int minStock;
  final int recommendedRestockQty;
  final String aiReason;
  final bool isResolved;
  final DateTime createdAt;

  factory RestockAlert.fromMap(Map<String, dynamic> map) {
    return RestockAlert(
      id: map['id'] as String? ?? '',
      productId: map['product_id'] as String? ?? '',
      productName: map['product_name'] as String? ?? '',
      currentAvailable: (map['current_available'] as num?)?.toInt() ?? 0,
      minStock: (map['min_stock'] as num?)?.toInt() ?? 3,
      recommendedRestockQty:
          (map['recommended_restock_qty'] as num?)?.toInt() ?? 10,
      aiReason: map['ai_reason'] as String? ?? '',
      isResolved: map['is_resolved'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
