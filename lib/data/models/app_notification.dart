import '../../core/utils/formatters.dart';
import '../../presentation/app_tabs.dart';
import 'order_record.dart';

enum NotificationType {
  orderNew,
  orderAccepted,
  orderCompleted,
  paymentMismatch;

  String get dbValue => switch (this) {
    NotificationType.orderNew => 'order_new',
    NotificationType.orderAccepted => 'order_accepted',
    NotificationType.orderCompleted => 'order_completed',
    NotificationType.paymentMismatch => 'payment_mismatch',
  };

  static NotificationType fromString(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'order_new' => NotificationType.orderNew,
      'order_accepted' => NotificationType.orderAccepted,
      'order_completed' => NotificationType.orderCompleted,
      'payment_mismatch' => NotificationType.paymentMismatch,
      _ => NotificationType.orderNew,
    };
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.sellerId,
    required this.type,
    required this.orderId,
    required this.orderCode,
    required this.customerName,
    required this.totalAmount,
    required this.paymentMethod,
    required this.reason,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String sellerId;
  final NotificationType type;
  final String? orderId;
  final String orderCode;
  final String customerName;
  final int totalAmount;
  final PaymentMethod paymentMethod;
  final String reason;
  final bool isRead;
  final DateTime createdAt;

  String get title {
    return switch (type) {
      NotificationType.orderNew => 'Pesanan masuk',
      NotificationType.orderAccepted => 'Pesanan diterima',
      NotificationType.orderCompleted => 'Pesanan selesai',
      NotificationType.paymentMismatch => _mismatchTitle,
    };
  }

  String get _mismatchTitle {
    final lower = reason.toLowerCase();
    if (lower.contains('kurang')) return 'Nominal kurang';
    if (lower.contains('lebih')) return 'Nominal lebih';
    if (lower.contains('tidak terbaca')) return 'Nominal tidak terbaca';
    return 'Nominal kurang';
  }

  String get body {
    final code = orderCode.isEmpty ? 'Pesanan' : orderCode;
    final name = customerName.isEmpty ? 'Pelanggan WA' : customerName;
    return switch (type) {
      NotificationType.orderNew =>
        '$code dari $name, ${formatRupiah(totalAmount)} (${paymentMethod.label})',
      NotificationType.orderAccepted =>
        '$code dari $name, ${formatRupiah(totalAmount)} (${paymentMethod.label})',
      NotificationType.orderCompleted =>
        '$code dari $name, ${formatRupiah(totalAmount)}',
      NotificationType.paymentMismatch =>
        reason.isEmpty
            ? '$code dari $name, nominal belum cocok'
            : '$code dari $name: $reason',
    };
  }

  int get targetTab => AppTabs.order;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      sellerId: sellerId,
      type: type,
      orderId: orderId,
      orderCode: orderCode,
      customerName: customerName,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      reason: reason,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    final rawData = map['data'];
    final data = rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : const <String, dynamic>{};

    return AppNotification(
      id: map['id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      type: NotificationType.fromString(map['type']?.toString()),
      orderId: map['order_id']?.toString(),
      orderCode: data['order_code']?.toString() ?? '',
      customerName: data['customer_name']?.toString() ?? 'Pelanggan WA',
      totalAmount: (data['total_amount'] as num?)?.toInt() ?? 0,
      paymentMethod: PaymentMethod.fromString(
        data['payment_method']?.toString(),
      ),
      reason: data['reason']?.toString() ?? '',
      isRead: map['is_read'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
