import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models/app_notification.dart';
import '../state/app_controller.dart';
import '../state/notification_controller.dart';
import 'app_tabs.dart';
import 'screens/beranda_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/order_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stok_screen.dart';
import 'widgets/app_chrome.dart';
import 'widgets/draggable_assistive_button.dart';
import 'widgets/notification_center_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.notificationController,
  });

  final AppController controller;
  final NotificationController notificationController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = AppTabs.beranda;
  StreamSubscription<AppNotification>? _notifSub;

  @override
  void initState() {
    super.initState();
    widget.controller.start();
    _bindNotifications();
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notificationController != widget.notificationController) {
      _notifSub?.cancel();
      _bindNotifications();
    }
  }

  void _bindNotifications() {
    widget.notificationController.start(
      onNotificationTap: () {
        if (mounted) _setTab(AppTabs.order);
      },
    );
    _notifSub = widget.notificationController.onForegroundOrderNew.listen((
      notif,
    ) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${notif.title}: ${notif.body}')),
      );
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.isLoading &&
            widget.controller.products.isEmpty &&
            widget.controller.orders.isEmpty) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final pages = [
          BerandaScreen(controller: widget.controller, onNavigateTab: _setTab),
          StokScreen(controller: widget.controller),
          SettingsScreen(controller: widget.controller),
          OrderScreen(controller: widget.controller),
          JadwalScreen(controller: widget.controller),
        ];

        return Scaffold(
          body: NotificationScope(
            controller: widget.notificationController,
            onNavigateTab: _setTab,
            child: Stack(
              children: [
                IndexedStack(index: _index, children: pages),
                if (widget.controller.settings.stockAlertEnabled ||
                    widget.controller.settings.overOrderAlertEnabled)
                  Positioned.fill(
                    child: DraggableAssistiveButton(
                      controller: widget.controller,
                      onNavigateTab: _setTab,
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FloatingGlassNav(
                    currentIndex: _index,
                    onSelect: _setTab,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
