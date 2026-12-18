import '../../core/utils/formatters.dart';

class HitlApproval {
  const HitlApproval({
    required this.id,
    required this.orderId,
    required this.orderCode,
    required this.customerPhone,
    required this.customerName,
    required this.itemsSummary,
    required this.expectedAmount,
    required this.detectedAmount,
    required this.statusCocok,
    required this.aiNotes,
    required this.proofImageUrl,
    required this.approvalStatus,
    required this.rejectReason,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String orderCode;
  final String customerPhone;
  final String customerName;
  final String itemsSummary;
  final int expectedAmount;
  final int detectedAmount;
  final String statusCocok;
  final String aiNotes;
  final String? proofImageUrl;
  final String approvalStatus;
  final String rejectReason;
  final DateTime createdAt;

  bool get isPending => approvalStatus.toLowerCase() == 'pending';
  bool get isRejected => approvalStatus.toLowerCase() == 'rejected';
  bool get isMatch => statusCocok.toLowerCase() == 'cocok';

  /// Selisih nominal terbaca terhadap total tagihan pada tabel orders.
  /// Negatif berarti kurang, positif berarti lebih, nol berarti persis sama.
  int amountDifferenceFor(int orderTotal) => detectedAmount - orderTotal;

  int get amountDifference => amountDifferenceFor(expectedAmount);

  bool isExactMatchFor(int orderTotal) =>
      detectedAmount > 0 && detectedAmount == orderTotal;

  bool get isExactMatch => isExactMatchFor(expectedAmount);

  String mismatchReasonFor(int orderTotal) {
    if (detectedAmount <= 0) return 'Nominal tidak terbaca';
    final diff = orderTotal - detectedAmount;
    if (diff > 0) return 'Nominal kurang ${formatRupiah(diff)}';
    if (diff < 0) return 'Nominal lebih ${formatRupiah(-diff)}';
    return '';
  }

  String get mismatchReason => mismatchReasonFor(expectedAmount);

  String rejectReasonOrSuggestedFor(int orderTotal) {
    if (rejectReason.trim().isNotEmpty) return rejectReason.trim();
    return mismatchReasonFor(orderTotal);
  }

  String get rejectReasonOrSuggested =>
      rejectReasonOrSuggestedFor(expectedAmount);

  factory HitlApproval.fromMap(Map<String, dynamic> map) {
    return HitlApproval(
      id: map['id'] as String? ?? '',
      orderId: map['order_id'] as String? ?? '',
      orderCode: map['order_code'] as String? ?? '',
      customerPhone: map['customer_phone'] as String? ?? '',
      customerName: map['customer_name'] as String? ?? 'Pelanggan WA',
      itemsSummary: map['items_summary'] as String? ?? '',
      expectedAmount: (map['expected_amount'] as num?)?.toInt() ?? 0,
      detectedAmount: (map['detected_amount'] as num?)?.toInt() ?? 0,
      statusCocok: map['status_cocok'] as String? ?? 'Cocok',
      aiNotes: map['ai_notes'] as String? ?? '',
      proofImageUrl: map['proof_image_url'] as String?,
      approvalStatus: map['approval_status'] as String? ?? 'Pending',
      rejectReason: map['reject_reason'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
