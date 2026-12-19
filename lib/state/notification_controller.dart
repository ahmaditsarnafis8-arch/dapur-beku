import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/error_message.dart';
import '../data/models/app_notification.dart';
import '../data/repositories/notification_repository.dart';
import '../data/services/local_notification_service.dart';

class NotificationController extends ChangeNotifier
    with WidgetsBindingObserver {
  NotificationController({
    required this.repo,
    required this.localNotifications,
    required this.userId,
  });

  final NotificationRepository repo;
  final LocalNotificationService localNotifications;
  final String userId;

  static const int maxFetchLimit = 50;

  List<AppNotification> notifications = const [];
  bool isLoading = false;
  String? errorMessage;

  RealtimeChannel? _channel;
  bool _started = false;
  bool _disposed = false;
  DateTime? _lastNotifiedAt;
  final Set<String> _notifiedIds = {};
  VoidCallback? _onNotificationTap;
  AppLifecycleState _lifecycleState =
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;

  final StreamController<AppNotification> _foregroundOrderNewCtrl =
      StreamController<AppNotification>.broadcast();

  Stream<AppNotification> get onForegroundOrderNew =>
      _foregroundOrderNewCtrl.stream;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  String get unreadBadgeLabel => unreadCount > 9 ? '9+' : '$unreadCount';

  bool get isInBackground =>
      _lifecycleState == AppLifecycleState.paused ||
      _lifecycleState == AppLifecycleState.hidden;

  String get _lastNotifiedKey => 'notif_last_notified_at_$userId';

  Future<void> start({VoidCallback? onNotificationTap}) async {
    _onNotificationTap = onNotificationTap;
    if (_started || _disposed) return;
    _started = true;

    WidgetsBinding.instance.addObserver(this);
    await localNotifications.initialize(
      onNotificationTap: () => _onNotificationTap?.call(),
    );
    await _loadLastNotifiedAt();
    await refresh();
    if (_disposed) return;

    _channel ??= repo.subscribeInserts(_handleRealtimeInsert);
    await localNotifications.requestPermissionAfterLogin(userId);
  }

  Future<void> _loadLastNotifiedAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastNotifiedKey);
      if (raw != null) {
        _lastNotifiedAt = DateTime.tryParse(raw)?.toUtc();
      }
      if (_lastNotifiedAt == null) {
        _lastNotifiedAt = DateTime.now().toUtc();
        await prefs.setString(
          _lastNotifiedKey,
          _lastNotifiedAt!.toIso8601String(),
        );
      }
    } catch (_) {
      _lastNotifiedAt ??= DateTime.now().toUtc();
    }
  }

  Future<void> _saveLastNotifiedAt(DateTime timestamp) async {
    final utc = timestamp.toUtc();
    if (_lastNotifiedAt != null && !utc.isAfter(_lastNotifiedAt!)) return;
    _lastNotifiedAt = utc;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastNotifiedKey, utc.toIso8601String());
    } catch (_) {
      // Abaikan kegagalan I/O lokal non-kritis.
    }
  }

  Future<void> refresh() async {
    if (_disposed) return;
    isLoading = true;
    notifyListeners();
    try {
      final fetched = await repo.fetchNotifications(limit: maxFetchLimit);
      if (_disposed) return;
      notifications = fetched;
      errorMessage = null;
      if (fetched.isNotEmpty) {
        await _saveLastNotifiedAt(fetched.first.createdAt);
      }
    } catch (e) {
      if (_disposed) return;
      errorMessage = friendlyError(e);
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void _handleRealtimeInsert(AppNotification notif) {
    if (_disposed || notif.id.isEmpty) return;

    final alreadyExists = notifications.any((n) => n.id == notif.id);
    if (!alreadyExists) {
      notifications = [
        notif,
        ...notifications,
      ].take(maxFetchLimit).toList(growable: false);
      notifyListeners();
    }

    final cutoff = _lastNotifiedAt;
    final isNewer =
        cutoff == null || notif.createdAt.toUtc().isAfter(cutoff.toUtc());
    if (!isNewer || _notifiedIds.contains(notif.id)) return;

    _notifiedIds.add(notif.id);
    _saveLastNotifiedAt(notif.createdAt);

    if (isInBackground) {
      localNotifications.showOrderNotification(notif);
    } else if (notif.type == NotificationType.orderNew &&
        !_foregroundOrderNewCtrl.isClosed) {
      _foregroundOrderNewCtrl.add(notif);
    }
  }

  Future<void> markAsRead(AppNotification notif) async {
    if (notif.isRead || _disposed) return;
    final previous = notifications;
    notifications = notifications
        .map((n) => n.id == notif.id ? n.copyWith(isRead: true) : n)
        .toList(growable: false);
    notifyListeners();

    try {
      await repo.markNotificationsRead(ids: [notif.id]);
    } catch (e) {
      if (_disposed) return;
      notifications = previous;
      errorMessage = friendlyError(e);
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0 || _disposed) return;
    final previous = notifications;
    notifications = notifications
        .map((n) => n.isRead ? n : n.copyWith(isRead: true))
        .toList(growable: false);
    notifyListeners();

    try {
      await repo.markNotificationsRead();
    } catch (e) {
      if (_disposed) return;
      notifications = previous;
      errorMessage = friendlyError(e);
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
    }
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      repo.unsubscribe(ch);
    }
    _foregroundOrderNewCtrl.close();
    super.dispose();
  }
}
