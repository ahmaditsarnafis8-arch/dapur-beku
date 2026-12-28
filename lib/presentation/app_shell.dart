import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models/app_notification.dart';
import '../state/app_controller.dart';
import '../state/blizzard_controller.dart';
import '../state/notification_controller.dart';
import '../state/theme_controller.dart';
import 'app_tabs.dart';
import 'screens/beranda_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/order_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stok_screen.dart';
import 'widgets/app_chrome.dart';
import 'widgets/draggable_assistive_button.dart';
import 'widgets/liquid_glass.dart';
import 'widgets/notification_center_sheet.dart';
import 'widgets/notifications_sheet.dart';
import 'widgets/tab_entrance.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.notificationController,
    required this.themeController,
  });

  final AppController controller;
  final NotificationController notificationController;
  final ThemeController themeController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with TickerProviderStateMixin {
  int _index = AppTabs.beranda;
  int _slideDirection = 0;
  final ValueNotifier<int> _openRestockSignal = ValueNotifier<int>(0);
  final ValueNotifier<int> _openJadwalKirimSignal = ValueNotifier<int>(0);
  final BlizzardController _blizzard = BlizzardController();
  late final AnimationController _blizzardAnimation;
  StreamSubscription<AppNotification>? _notifSub;

  @override
  void initState() {
    super.initState();
    _blizzardAnimation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    widget.controller.start();
    _bindNotifications();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blizzardAnimation.stop();
      _blizzardAnimation.value = 0.32;
    } else if (!_blizzardAnimation.isAnimating) {
      _blizzardAnimation.repeat();
    }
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
    _blizzardAnimation.dispose();
    _blizzard.dispose();
    _openRestockSignal.dispose();
    _openJadwalKirimSignal.dispose();
    super.dispose();
  }

  void _setTab(int i) {
    if (i == _index) return;
    setState(() {
      _slideDirection = i > _index ? 1 : -1;
      _index = i;
    });
  }

  void _openRestockTab() {
    _openRestockSignal.value++;
    _setTab(AppTabs.jadwal);
  }

  void _openJadwalKirimTab() {
    _openJadwalKirimSignal.value++;
    _setTab(AppTabs.jadwal);
  }

  void _openNotifications() =>
      showNotificationsSheet(context, widget.controller, _setTab);

  Widget _glassTab({required bool active, required Widget child}) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: ListenableBuilder(
        listenable: _blizzard,
        child: child,
        builder: (context, page) {
          return LiquidGlass(
            borderRadius: const BorderRadius.all(Radius.circular(30)),
            blur: 22,
            frost: _blizzard.frost,
            snowAnimation: _blizzardAnimation,
            snowEnabled: _blizzard.blizzard && _blizzard.flakes,
            snowDensity: _blizzard.density,
            animateSnow: active && !reduceMotion,
            child: page!,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);

    return BlizzardScope(
      config: _blizzard,
      animation: _blizzardAnimation,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: ListenableBuilder(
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
            _glassTab(
              active: _index == AppTabs.beranda,
              child: TabEntrance(
                isActive: _index == AppTabs.beranda,
                slideDirection: _slideDirection,
                child: BerandaScreen(
                  controller: widget.controller,
                  onNavigateTab: _setTab,
                  onNotificationTap: _openNotifications,
                ),
              ),
            ),
            _glassTab(
              active: _index == AppTabs.stok,
              child: TabEntrance(
                isActive: _index == AppTabs.stok,
                slideDirection: _slideDirection,
                child: StokScreen(
                  controller: widget.controller,
                  onNotificationTap: _openNotifications,
                ),
              ),
            ),
            _glassTab(
              active: _index == AppTabs.settings,
              child: TabEntrance(
                isActive: _index == AppTabs.settings,
                slideDirection: _slideDirection,
                child: SettingsScreen(
                  controller: widget.controller,
                  themeController: widget.themeController,
                  onNotificationTap: _openNotifications,
                ),
              ),
            ),
            _glassTab(
              active: _index == AppTabs.order,
              child: TabEntrance(
                isActive: _index == AppTabs.order,
                slideDirection: _slideDirection,
                child: OrderScreen(
                  controller: widget.controller,
                  onNotificationTap: _openNotifications,
                ),
              ),
            ),
            _glassTab(
              active: _index == AppTabs.jadwal,
              child: TabEntrance(
                isActive: _index == AppTabs.jadwal,
                slideDirection: _slideDirection,
                child: JadwalScreen(
                  controller: widget.controller,
                  onNotificationTap: _openNotifications,
                  openRestockSignal: _openRestockSignal,
                  openKirimSignal: _openJadwalKirimSignal,
                ),
              ),
            ),
          ];

          final showOrb =
              widget.controller.settings.stockAlertEnabled ||
              widget.controller.settings.overOrderAlertEnabled;

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: BlizzardBackdrop(
                    config: _blizzard,
                    animation: _blizzardAnimation,
                  ),
                ),
                NotificationScope(
                  controller: widget.notificationController,
                  onNavigateTab: _setTab,
                  child: Stack(
                    children: [
                      IndexedStack(
                        index: _index,
                        sizing: StackFit.expand,
                        children: pages,
                      ),
                      if (showOrb)
                        Positioned.fill(
                          child: DraggableAssistiveButton(
                            controller: widget.controller,
                            onNavigateTab: _setTab,
                            onNavigateRestock: _openRestockTab,
                            onNavigateJadwalKirim: _openJadwalKirimTab,
                          ),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: FloatingGlassNav(
                          currentIndex: _index,
                          orderBadgeCount: widget.controller.incomingOrderCount,
                          jadwalBadgeCount: widget.controller.jadwalTotalCount,
                          onSelect: _setTab,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }
}
