import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola preferensi tema (Sistem, Terang, Gelap) secara lokal di perangkat.
class ThemeController extends ChangeNotifier {
  static const String storageKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<void> load() async {
    final previous = _mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      _mode = parseThemeMode(prefs.getString(storageKey));
    } catch (_) {
      _mode = ThemeMode.system;
    }
    if (_mode != previous) {
      notifyListeners();
    }
  }

  Future<void> setMode(ThemeMode next) async {
    if (next == _mode) return;
    _mode = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, encodeThemeMode(next));
    } catch (_) {
      // Abaikan kegagalan I/O lokal non-kritis.
    }
  }

  static ThemeMode parseThemeMode(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.system,
    };
  }

  static String encodeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
