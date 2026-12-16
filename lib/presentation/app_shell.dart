import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import 'screens/beranda_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/order_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stok_screen.dart';
import 'widgets/ai_assistive_button.dart';
import 'widgets/app_chrome.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.start();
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
          body: Stack(
            children: [
              IndexedStack(index: _index, children: pages),
              if (widget.controller.settings.stockAlertEnabled ||
                  widget.controller.settings.overOrderAlertEnabled)
                Positioned(
                  right: 16,
                  bottom: 96 + MediaQuery.paddingOf(context).bottom,
                  child: AiAssistiveButton(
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
        );
      },
    );
  }
}
