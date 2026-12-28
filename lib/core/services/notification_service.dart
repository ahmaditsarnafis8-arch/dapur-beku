import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan notifikasi lokal Android untuk order masuk, diterima, dan selesai.
abstract final class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _nextId = 100;

  static const _channelId = 'dapur_beku_orders';
  static const _channelName = 'Pesanan Dapur Beku';
  static const _channelDesc =
      'Notifikasi pesanan masuk, pembayaran diterima, dan pesanan selesai';
  static const _primaryIcon = 'ic_stat_notification';
  static const _fallbackIcon = '@mipmap/ic_launcher';

  static Future<void> init({bool requestPermission = false}) async {
    if (_initialized || kIsWeb) return;
    try {
      await _initializePlugin(_primaryIcon);
    } catch (e) {
      debugPrint('Gagal init notifikasi dengan $_primaryIcon: $e');
      try {
        await _initializePlugin(_fallbackIcon);
      } catch (fallbackErr) {
        debugPrint('Gagal init notifikasi dengan $_fallbackIcon: $fallbackErr');
        return;
      }
    }

    try {
      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (requestPermission) {
        await androidImpl?.requestNotificationsPermission();
      }
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Gagal konfigurasi channel notifikasi: $e');
    }
  }

  static Future<void> _initializePlugin(String icon) async {
    final androidInit = AndroidInitializationSettings(icon);
    final initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);
  }

  static Future<void> show({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      if (!_initialized) {
        await init();
      }
      if (!_initialized) return;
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
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi lokal: $e');
    }
  }
}
