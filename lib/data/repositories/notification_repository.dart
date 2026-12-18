import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';

class NotificationRepository {
  NotificationRepository(this._client);

  final SupabaseClient _client;

  String get _sellerId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw const AuthException('Sesi login tidak ditemukan.');
    }
    return uid;
  }

  Future<List<AppNotification>> fetchNotifications({int limit = 50}) async {
    final rows = await _client
        .from('seller_notifications')
        .select()
        .eq('seller_id', _sellerId)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map<AppNotification>((r) => AppNotification.fromMap(r)).toList();
  }

  Future<void> markNotificationsRead({List<String>? ids}) async {
    await _client.rpc(
      'mark_notifications_read',
      params: {'p_ids': ids},
    );
  }

  RealtimeChannel subscribeInserts(
    void Function(AppNotification notification) onInsert,
  ) {
    final uid = _sellerId;
    final channel = _client.channel('dapur-beku-notif-$uid');
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'seller_notifications',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'seller_id',
        value: uid,
      ),
      callback: (payload) {
        if (payload.newRecord.isNotEmpty) {
          onInsert(AppNotification.fromMap(payload.newRecord));
        }
      },
    );
    return channel.subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
