import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'screens/beranda_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/order_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stok_screen.dart';
import 'widgets/ai_assistive_button.dart';
import 'widgets/app_chrome.dart';
import 'widgets/notifications_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  Offset? _orbOffset;

  @override
  void initState() {
    super.initState();
    widget.controller.start();
  }

  void _setTab(int i) => setState(() => _index = i);

  void _openNotifications() =>
      showNotificationsSheet(context, widget.controller, _setTab);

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
          BerandaScreen(
            controller: widget.controller,
            onNavigateTab: _setTab,
            onNotificationTap: _openNotifications,
          ),
          StokScreen(
            controller: widget.controller,
            onNotificationTap: _openNotifications,
          ),
          SettingsScreen(
            controller: widget.controller,
            onNotificationTap: _openNotifications,
          ),
          OrderScreen(
            controller: widget.controller,
            onNotificationTap: _openNotifications,
          ),
          JadwalScreen(
            controller: widget.controller,
            onNotificationTap: _openNotifications,
          ),
        ];

        final showOrb =
            widget.controller.settings.stockAlertEnabled ||
            widget.controller.settings.overOrderAlertEnabled;

        return Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              const orbSize = 54.0;
              final pad = MediaQuery.paddingOf(context);
              final maxX = (constraints.maxWidth - orbSize - 8).clamp(
                8.0,
                2000.0,
              );
              final minY = pad.top + 8;
              final maxY = (constraints.maxHeight - orbSize - pad.bottom - 90)
                  .clamp(minY, 2000.0);

              final pos =
                  _orbOffset ??
                  Offset(
                    constraints.maxWidth - orbSize - 16,
                    constraints.maxHeight - orbSize - pad.bottom - 96,
                  );
              final clampedX = pos.dx.clamp(8.0, maxX);
              final clampedY = pos.dy.clamp(minY, maxY);

              return Stack(
                children: [
                  IndexedStack(index: _index, children: pages),
                  if (showOrb)
                    Positioned(
                      left: clampedX,
                      top: clampedY,
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          setState(() {
                            final current = _orbOffset ?? pos;
                            _orbOffset = Offset(
                              (current.dx + details.delta.dx).clamp(8.0, maxX),
                              (current.dy + details.delta.dy).clamp(minY, maxY),
                            );
                          });
                        },
                        child: AiAssistiveButton(
                          controller: widget.controller,
                          onNavigateTab: _setTab,
                        ),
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
              );
            },
          ),
        );
      },
    );
  }
}
