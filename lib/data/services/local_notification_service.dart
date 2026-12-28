import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

class LocalNotificationService {
  static const String channelId = 'dapur_beku_order';
  static const String channelName = 'Pesanan';
  static const String channelDescription =
      'Notifikasi pesanan masuk, diterima, selesai, dan selisih pembayaran';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  VoidCallback? _onNotificationTap;

  Future<void> initialize({required VoidCallback onNotificationTap}) async {
    _onNotificationTap = onNotificationTap;
    if (_initialized || kIsWeb) return;

    try {
      try {
        await _initializeWithIcon('ic_stat_notification');
      } catch (_) {
        await _initializeWithIcon('@mipmap/ic_launcher');
      }

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Aman di lingkungan test atau platform tanpa implementasi lokal.
    }
  }

  Future<void> _initializeWithIcon(String icon) async {
    final androidInit = AndroidInitializationSettings(icon);
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    final settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (_) => _onNotificationTap?.call(),
    );
  }

  /// Minta izin POST_NOTIFICATIONS setelah login (bukan saat cold start).
  Future<void> requestPermissionAfterLogin(String userId) async {
    if (kIsWeb || userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final askedKey = 'notif_permission_prompted_$userId';
      if (prefs.getBool(askedKey) == true) return;
      await prefs.setBool(askedKey, true);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {
      // Abaikan jika plugin tidak tersedia di platform saat ini.
    }
  }

  Future<void> showOrderNotification(AppNotification notification) async {
    if (kIsWeb || !_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwinDetails = DarwinNotificationDetails();
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );

      final id = notification.id.hashCode & 0x7fffffff;
      await _plugin.show(
        id,
        notification.title,
        notification.body,
        details,
        payload: notification.orderId ?? notification.id,
      );
    } catch (_) {
      // Jangan mengganggu alur aplikasi bila notifikasi lokal gagal tampil.
    }
  }
}
