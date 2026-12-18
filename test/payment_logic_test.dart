import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:dapur_beku/data/models/hitl_approval.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:flutter_test/flutter_test.dart';

HitlApproval _makeApproval({
  int expectedAmount = 50000,
  int detectedAmount = 50000,
  String approvalStatus = 'Pending',
  String rejectReason = '',
}) {
  return HitlApproval(
    id: 'hitl-1',
    orderId: 'order-1',
    orderCode: 'ORD-001',
    customerPhone: '628123456789',
    customerName: 'Budi',
    itemsSummary: '2x Dimsum Ayam',
    expectedAmount: expectedAmount,
    detectedAmount: detectedAmount,
    statusCocok: detectedAmount == expectedAmount ? 'Cocok' : 'Tidak Cocok',
    aiNotes: '',
    proofImageUrl: null,
    approvalStatus: approvalStatus,
    rejectReason: rejectReason,
    createdAt: DateTime(2026, 12, 18, 10, 0),
  );
}

OrderRecord _makeOrder({
  PaymentMethod paymentMethod = PaymentMethod.transfer,
  String paymentStatus = 'Menunggu Bayar',
  String fulfillmentStatus = 'Diproses',
  int totalAmount = 50000,
}) {
  return OrderRecord(
    id: 'order-1',
    orderCode: 'ORD-001',
    customerPhone: '628123456789',
    customerName: 'Budi',
    items: const [],
    totalAmount: totalAmount,
    deliveryMethod: 'Ambil Sendiri',
    deliveryNotes: '',
    scheduledDate: DateTime(2026, 12, 18),
    scheduledTime: '14:00',
    paymentStatus: paymentStatus,
    fulfillmentStatus: fulfillmentStatus,
    createdAt: DateTime(2026, 12, 18, 10, 0),
    paymentMethod: paymentMethod,
  );
}

void main() {
  group('PaymentMethod parsing', () {
    test('mengenali cash (case-insensitive) dan default transfer', () {
      expect(PaymentMethod.fromString('cash'), PaymentMethod.cash);
      expect(PaymentMethod.fromString('CASH'), PaymentMethod.cash);
      expect(PaymentMethod.fromString(' cash '), PaymentMethod.cash);
      expect(PaymentMethod.fromString('transfer'), PaymentMethod.transfer);
      expect(PaymentMethod.fromString(null), PaymentMethod.transfer);
      expect(PaymentMethod.fromString(''), PaymentMethod.transfer);
      expect(PaymentMethod.fromString('qris'), PaymentMethod.transfer);
    });

    test('OrderRecord.fromMap default ke transfer bila payment_method kosong', () {
      final legacyOrder = OrderRecord.fromMap({
        'id': '1',
        'order_code': 'ORD-100',
      });
      expect(legacyOrder.paymentMethod, PaymentMethod.transfer);
      expect(legacyOrder.isCash, isFalse);

      final cashOrder = OrderRecord.fromMap({
        'id': '2',
        'order_code': 'ORD-101',
        'payment_method': 'cash',
        'payment_status': 'Bayar di Tempat',
      });
      expect(cashOrder.paymentMethod, PaymentMethod.cash);
      expect(cashOrder.isCash, isTrue);
    });
  });

  group('OrderRecord.isConfirmed & isPaid', () {
    test('cash dengan Bayar di Tempat terkonfirmasi tapi belum lunas', () {
      final cashCod = _makeOrder(
        paymentMethod: PaymentMethod.cash,
        paymentStatus: 'Bayar di Tempat',
      );
      expect(cashCod.isCash, isTrue);
      expect(cashCod.isCashOnDelivery, isTrue);
      expect(cashCod.isPaid, isFalse);
      expect(cashCod.isConfirmed, isTrue);
    });

    test('cash setelah selesai menjadi Lunas tetap terkonfirmasi dan masuk pendapatan', () {
      final cashDone = _makeOrder(
        paymentMethod: PaymentMethod.cash,
        paymentStatus: 'Lunas',
        fulfillmentStatus: 'Selesai',
      );
      expect(cashDone.isPaid, isTrue);
      expect(cashDone.isConfirmed, isTrue);
    });

    test('transfer Menunggu Bayar belum terkonfirmasi, Lunas terkonfirmasi', () {
      final waiting = _makeOrder(
        paymentMethod: PaymentMethod.transfer,
        paymentStatus: 'Menunggu Bayar',
      );
      expect(waiting.isPaid, isFalse);
      expect(waiting.isConfirmed, isFalse);

      final paid = _makeOrder(
        paymentMethod: PaymentMethod.transfer,
        paymentStatus: 'Lunas',
      );
      expect(paid.isPaid, isTrue);
      expect(paid.isConfirmed, isTrue);
    });

    test('order dibatalkan tidak terkonfirmasi meski metode cash', () {
      final cancelled = _makeOrder(
        paymentMethod: PaymentMethod.cash,
        paymentStatus: 'Dibatalkan',
      );
      expect(cancelled.isConfirmed, isFalse);
    });
  });

  group('HitlApproval pencocokan nominal terhadap orders.total_amount', () {
    test('nominal sama persis lolos verifikasi', () {
      // Simulasi expectedAmount bot keliru, sumber kebenaran tetap total order (50.000)
      final approval = _makeApproval(
        expectedAmount: 40000,
        detectedAmount: 50000,
      );
      expect(approval.isExactMatchFor(50000), isTrue);
      expect(approval.amountDifferenceFor(50000), 0);
      expect(approval.mismatchReasonFor(50000), '');
    });

    test('nominal kurang menghasilkan alasan Nominal kurang Rp X', () {
      final approval = _makeApproval(detectedAmount: 45000);
      expect(approval.isExactMatchFor(50000), isFalse);
      expect(approval.amountDifferenceFor(50000), -5000);
      expect(
        approval.mismatchReasonFor(50000),
        'Nominal kurang ${formatRupiah(5000)}',
      );
    });

    test('nominal lebih menghasilkan alasan Nominal lebih Rp X', () {
      final approval = _makeApproval(detectedAmount: 55000);
      expect(approval.isExactMatchFor(50000), isFalse);
      expect(approval.amountDifferenceFor(50000), 5000);
      expect(
        approval.mismatchReasonFor(50000),
        'Nominal lebih ${formatRupiah(5000)}',
      );
    });

    test('nominal <= 0 dianggap tidak terbaca', () {
      final zero = _makeApproval(detectedAmount: 0);
      final negative = _makeApproval(detectedAmount: -1000);
      expect(zero.isExactMatchFor(50000), isFalse);
      expect(zero.mismatchReasonFor(50000), 'Nominal tidak terbaca');
      expect(negative.isExactMatchFor(50000), isFalse);
      expect(negative.mismatchReasonFor(50000), 'Nominal tidak terbaca');
    });

    test('rejectReasonOrSuggestedFor memprioritaskan rejectReason DB bila ada', () {
      final rejected = _makeApproval(
        detectedAmount: 45000,
        approvalStatus: 'Rejected',
        rejectReason: 'Nominal kurang Rp 5.000',
      );
      expect(
        rejected.rejectReasonOrSuggestedFor(50000),
        'Nominal kurang Rp 5.000',
      );
    });
  });

  group('SellerSettings payment flags', () {
    test('default aman bila field DB belum ada', () {
      final s = SellerSettings.fromMap({'id': 'u1'});
      expect(s.acceptCash, isTrue);
      expect(s.acceptTransfer, isTrue);
      expect(s.transferAutoApprove, isTrue);
    });

    test('membaca flag metode pembayaran dari map', () {
      final s = SellerSettings.fromMap({
        'id': 'u1',
        'accept_cash': false,
        'accept_transfer': true,
        'transfer_auto_approve': false,
      });
      expect(s.acceptCash, isFalse);
      expect(s.acceptTransfer, isTrue);
      expect(s.transferAutoApprove, isFalse);
    });
  });
}
