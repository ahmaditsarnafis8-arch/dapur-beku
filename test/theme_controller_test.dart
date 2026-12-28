import 'package:dapur_beku/state/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeController', () {
    test('default awal adalah ThemeMode.light', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = ThemeController();
      expect(controller.mode, ThemeMode.light);

      await controller.load();
      expect(controller.mode, ThemeMode.light);
    });

    test('setMode(dark) tersimpan dan dibaca oleh instance baru', () async {
      SharedPreferences.setMockInitialValues({});
      final writer = ThemeController();
      await writer.load();
      await writer.setMode(ThemeMode.dark);

      expect(writer.mode, ThemeMode.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeController.storageKey), 'dark');

      final reader = ThemeController();
      await reader.load();
      expect(reader.mode, ThemeMode.dark);
    });

    test('nilai rusak atau tidak dikenal diperlakukan sebagai light', () async {
      SharedPreferences.setMockInitialValues({
        ThemeController.storageKey: 'sepia_invalid',
      });
      final controller = ThemeController();
      await controller.load();
      expect(controller.mode, ThemeMode.light);
    });

    test('notifyListeners terpanggil hanya saat nilai berubah', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = ThemeController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setMode(ThemeMode.light);
      expect(notifications, 0);

      await controller.setMode(ThemeMode.dark);
      expect(notifications, 1);
      expect(controller.mode, ThemeMode.dark);

      await controller.setMode(ThemeMode.dark);
      expect(notifications, 1);

      await controller.setMode(ThemeMode.system);
      expect(notifications, 2);
      expect(controller.mode, ThemeMode.system);
    });
  });
}
