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

  String get _sellerId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const AuthException('Sesi login tidak ditemukan.');
    }
    return uid;
  }

  Future<List<Product>> fetchProducts() async {
    final rows = await _client
        .from('products')
        .select()
        .eq('seller_id', _sellerId)
        .order('nama');
    return rows.map<Product>((r) => Product.fromMap(r)).toList();
  }

  Future<List<OrderRecord>> fetchOrders() async {
    final rows = await _client
        .from('orders')
        .select()
        .eq('seller_id', _sellerId)
        .order('created_at', ascending: false);
    return rows.map<OrderRecord>((r) => OrderRecord.fromMap(r)).toList();
  }

  Future<List<HitlApproval>> fetchApprovals() async {
    final rows = await _client
        .from('hitl_approvals')
        .select()
        .eq('seller_id', _sellerId)
        .order('created_at', ascending: false);
    return rows.map<HitlApproval>((r) => HitlApproval.fromMap(r)).toList();
  }

  Future<List<RestockAlert>> fetchRestockAlerts() async {
    final rows = await _client
        .from('restock_alerts')
        .select()
        .eq('seller_id', _sellerId)
        .eq('is_resolved', false)
        .order('created_at', ascending: false);
    return rows.map<RestockAlert>((r) => RestockAlert.fromMap(r)).toList();
  }

  Future<SellerSettings> fetchSettings() async {
    final uid = _sellerId;
    final row = await _client
        .from('seller_settings')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (row == null) {
      final fallbackName =
          (_client.auth.currentUser?.userMetadata?['store_name'] as String?) ??
          'Dapur Beku';
      await _client.from('seller_settings').upsert({
        'id': uid,
        'store_name': fallbackName,
        'payment_instruction': 'Silakan transfer lalu kirim foto bukti transfer ke chat ini ya Kak.',
      });
      final created = await _client
          .from('seller_settings')
          .select()
          .eq('id', uid)
          .maybeSingle();
      return created == null
          ? SellerSettings.empty()
          : SellerSettings.fromMap(created);
    }
    return SellerSettings.fromMap(row);
  }

  /// Subscribe ke perubahan tabel operasional milik toko ini secara real-time.
  RealtimeChannel subscribeAll(void Function() onChanged) {
    final uid = _sellerId;
    final channel = _client.channel('dapur-beku-seller-$uid');
    const tables = [
      'products',
      'orders',
      'hitl_approvals',
      'restock_alerts',
      'seller_settings',
      'wa_sessions',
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

  Future<void> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int availableStock,
  }) async {
    await _client.rpc(
      'update_product',
      params: {
        'p_product_id': id,
        'p_nama': nama.trim(),
        'p_harga': harga,
        'p_available_stock': availableStock,
      },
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
    final uid = _sellerId;
    final slug = nama
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id = 'prod_${slug}_${DateTime.now().millisecondsSinceEpoch % 10000}';

    await _client.from('products').insert({
      'id': id,
      'seller_id': uid,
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

  Future<void> deleteProduct(String productId) async {
    final row = await _client
        .from('products')
        .select('booked_stock')
        .eq('id', productId)
        .eq('seller_id', _sellerId)
        .maybeSingle();

    final booked = (row?['booked_stock'] as num?)?.toInt() ?? 0;
    if (booked > 0) {
      throw PostgrestException(
        message:
            'Menu masih dipesan pembeli ($booked unit). Selesaikan atau batalkan pesanan dulu.',
      );
    }

    await _client
        .from('products')
        .delete()
        .eq('id', productId)
        .eq('seller_id', _sellerId);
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
        .eq('id', orderId)
        .eq('seller_id', _sellerId);
  }

  Future<void> applyRestockAlert(String alertId) async {
    await _client.rpc('apply_restock_alert', params: {'p_alert_id': alertId});
  }

  /// Memicu bot Pterodactyl menghasilkan kode pairing 8 digit untuk toko ini.
  Future<void> requestWaPairing(String rawPhone) async {
    final uid = _sellerId;
    final phone = normalizeWaPhone(rawPhone);
    if (phone.length < 10) {
      throw const PostgrestException(message: 'Nomor WhatsApp tidak valid.');
    }
    final now = DateTime.now().toIso8601String();
    await _client
        .from('seller_settings')
        .update({
          'wa_phone': phone,
          'wa_pairing_code': '',
          'wa_status': 'pairing',
          'updated_at': now,
        })
        .eq('id', uid);

    await _client.from('wa_sessions').upsert({
      'session_id': uid,
      'seller_id': uid,
      'wa_phone': phone,
      'wa_pairing_code': '',
      'wa_status': 'pairing',
      'updated_at': now,
    });
  }

  Future<void> requestWaDisconnect() async {
    final uid = _sellerId;
    final now = DateTime.now().toIso8601String();
    await _client
        .from('seller_settings')
        .update({'wa_status': 'disconnect_requested', 'updated_at': now})
        .eq('id', uid);

    await _client
        .from('wa_sessions')
        .update({'wa_status': 'disconnect_requested', 'updated_at': now})
        .eq('session_id', uid);
  }

  Future<void> updateSettings(Map<String, dynamic> fields) async {
    await _client
        .from('seller_settings')
        .update({...fields, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', _sellerId);
  }
}
