import 'package:dapur_beku/data/models/app_notification.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/presentation/app_tabs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppNotification rendering & mapping (D5)', () {
    test('order_new Cash merender judul, nominal rupiah, dan metode tanpa nomor WA', () {
      final n = AppNotification.fromMap({
        'id': 'notif-1',
        'seller_id': 'seller-1',
        'type': 'order_new',
        'order_id': 'order-1',
        'is_read': false,
        'created_at': '2026-12-18T10:00:00Z',
        'data': {
          'order_code': 'ORD-123',
          'customer_name': 'Budi',
          'customer_phone': '6281234567890',
          'total_amount': 45000,
          'payment_method': 'cash',
        },
      });

      expect(n.type, NotificationType.orderNew);
      expect(n.paymentMethod, PaymentMethod.cash);
      expect(n.title, 'Pesanan masuk');
      expect(n.body, 'ORD-123 dari Budi, Rp.45.000 (Tunai)');
      expect(n.body.contains('6281234567890'), isFalse);
      expect(n.targetTab, AppTabs.order);
    });

    test('order_accepted & order_completed merender teks sesuai tipe', () {
      final accepted = AppNotification.fromMap({
        'id': 'notif-2',
        'seller_id': 'seller-1',
        'type': 'order_accepted',
        'order_id': 'order-2',
        'data': {
          'order_code': 'ORD-124',
          'customer_name': 'Sari',
          'total_amount': 70000,
          'payment_method': 'transfer',
        },
      });
      expect(accepted.title, 'Pesanan diterima');
      expect(accepted.body, 'ORD-124 dari Sari, Rp.70.000 (Transfer)');
      expect(accepted.targetTab, AppTabs.order);

      final completed = AppNotification.fromMap({
        'id': 'notif-3',
        'seller_id': 'seller-1',
        'type': 'order_completed',
        'order_id': 'order-3',
        'data': {
          'order_code': 'ORD-125',
          'customer_name': 'Ani',
          'total_amount': 35000,
          'payment_method': 'cash',
        },
      });
      expect(completed.title, 'Pesanan selesai');
      expect(completed.body, 'ORD-125 dari Ani, Rp.35.000');
      expect(completed.targetTab, AppTabs.order);
    });

    test('payment_mismatch merender judul & alasan selisih tanpa nomor WA', () {
      final under = AppNotification.fromMap({
        'id': 'notif-4',
        'seller_id': 'seller-1',
        'type': 'payment_mismatch',
        'order_id': 'order-4',
        'data': {
          'order_code': 'ORD-126',
          'customer_name': 'Rudi',
          'total_amount': 50000,
          'payment_method': 'transfer',
          'reason': 'Nominal kurang Rp 5.000',
        },
      });
      expect(under.title, 'Nominal kurang');
      expect(under.body, 'ORD-126 dari Rudi: Nominal kurang Rp 5.000');
      expect(under.targetTab, AppTabs.order);

      final over = AppNotification.fromMap({
        'id': 'notif-5',
        'seller_id': 'seller-1',
        'type': 'payment_mismatch',
        'data': {
          'order_code': 'ORD-127',
          'customer_name': 'Dina',
          'reason': 'Nominal lebih Rp 2.000',
        },
      });
      expect(over.title, 'Nominal lebih');
      expect(over.body, 'ORD-127 dari Dina: Nominal lebih Rp 2.000');
    });
  });
}
