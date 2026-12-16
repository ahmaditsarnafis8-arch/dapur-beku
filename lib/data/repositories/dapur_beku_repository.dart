import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/formatters.dart';
import '../models/hitl_approval.dart';
import '../models/order_record.dart';
import '../models/product.dart';
import '../models/restock_alert.dart';
import '../models/seller_settings.dart';

class DapurBekuRepository {
  DapurBekuRepository(this._client);

  final SupabaseClient _client;

  Future<List<Product>> fetchProducts() async {
    final rows = await _client.from('products').select().order('nama');
    return rows.map<Product>((r) => Product.fromMap(r)).toList();
  }

  Future<List<OrderRecord>> fetchOrders() async {
    final rows = await _client
        .from('orders')
        .select()
        .order('created_at', ascending: false);
    return rows.map<OrderRecord>((r) => OrderRecord.fromMap(r)).toList();
  }

  Future<List<HitlApproval>> fetchApprovals() async {
    final rows = await _client
        .from('hitl_approvals')
        .select()
        .order('created_at', ascending: false);
    return rows.map<HitlApproval>((r) => HitlApproval.fromMap(r)).toList();
  }

  Future<List<RestockAlert>> fetchRestockAlerts() async {
    final rows = await _client
        .from('restock_alerts')
        .select()
        .eq('is_resolved', false)
        .order('created_at', ascending: false);
    return rows.map<RestockAlert>((r) => RestockAlert.fromMap(r)).toList();
  }

  Future<SellerSettings> fetchSettings() async {
    final row = await _client
        .from('seller_settings')
        .select()
        .eq('id', 'default_store')
        .maybeSingle();
    if (row == null) return SellerSettings.empty();
    return SellerSettings.fromMap(row);
  }

  /// Subscribe ke perubahan tabel operasional secara real-time.
  RealtimeChannel subscribeAll(void Function() onChanged) {
    final channel = _client.channel('dapur-beku-seller-app');
    const tables = [
      'products',
      'orders',
      'hitl_approvals',
      'restock_alerts',
      'seller_settings',
    ];
    for (final table in tables) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChanged(),
      );
    }
    return channel.subscribe();
  }

  Future<void> adjustStock(String productId, int delta) async {
    await _client.rpc(
      'adjust_product_stock',
      params: {'p_product_id': productId, 'p_delta': delta},
    );
  }

  Future<void> addProduct({
    required String nama,
    required int harga,
    required int availableStock,
    required int minStock,
    required String satuan,
    List<String> aliases = const [],
  }) async {
    final slug = nama
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id = 'prod_${slug}_${DateTime.now().millisecondsSinceEpoch % 1000}';

    await _client.from('products').insert({
      'id': id,
      'nama': nama.trim(),
      'aliases': aliases,
      'harga': harga,
      'available_stock': availableStock,
      'booked_stock': 0,
      'min_stock': minStock,
      'satuan': satuan.trim().isEmpty ? 'pack' : satuan.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> approveOrderPayment({
    required String orderId,
    String? approvalId,
  }) async {
    await _client.rpc(
      'approve_order_payment',
      params: {
        'p_order_id': orderId,
        if (approvalId != null) 'p_approval_id': approvalId,
      },
    );
  }

  Future<void> rejectOrderPayment({
    required String approvalId,
    required String reason,
  }) async {
    await _client.rpc(
      'reject_order_payment',
      params: {'p_approval_id': approvalId, 'p_reason': reason.trim()},
    );
  }

  Future<void> updateOrderFulfillmentStatus(
    String orderId,
    String status,
  ) async {
    await _client
        .from('orders')
        .update({'fulfillment_status': status})
        .eq('id', orderId);
  }

  Future<void> applyRestockAlert(String alertId) async {
    await _client.rpc('apply_restock_alert', params: {'p_alert_id': alertId});
  }

  /// Memicu bot Pterodactyl menghasilkan kode pairing 8 digit via Realtime.
  Future<void> requestWaPairing(String rawPhone) async {
    final phone = normalizeWaPhone(rawPhone);
    if (phone.length < 10) {
      throw const PostgrestException(message: 'Nomor WhatsApp tidak valid.');
    }
    await _client
        .from('seller_settings')
        .update({
          'wa_phone': phone,
          'wa_pairing_code': '',
          'wa_status': 'pairing',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', 'default_store');
  }

  Future<void> requestWaDisconnect() async {
    await _client
        .from('seller_settings')
        .update({
          'wa_status': 'disconnect_requested',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', 'default_store');
  }

  Future<void> updateSettings(Map<String, dynamic> fields) async {
    await _client
        .from('seller_settings')
        .update({...fields, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', 'default_store');
  }
}
