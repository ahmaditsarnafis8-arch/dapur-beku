import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan notifikasi lokal Android untuk order masuk, diterima, dan selesai.
abstract final class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _nextId = 100;

  static const _channelId = 'dapur_beku_orders';
  static const _channelName = 'Pesanan Dapur Beku';
  static const _channelDesc =
      'Notifikasi order masuk, pembayaran diterima, dan pesanan selesai';

  static Future<void> init() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings(
      '@drawable/ic_stat_notification',
    );
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.high,
      ),
    );
    _initialized = true;
  }

  static Future<void> show({
    required String title,
    required String body,
  }) async {
    if (!_initialized) {
      await init();
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(_nextId++, title, body, details);
  }
}
