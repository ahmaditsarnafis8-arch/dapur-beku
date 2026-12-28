import 'package:flutter/foundation.dart';

/// Tingkat kepadatan partikel badai salju latar belakang.
enum BlizzardDensity { light, storm, whiteout }

extension BlizzardDensityX on BlizzardDensity {
  String get label => switch (this) {
    BlizzardDensity.light => 'Light',
    BlizzardDensity.storm => 'Storm',
    BlizzardDensity.whiteout => 'Whiteout',
  };

  int get flakeCount => switch (this) {
    BlizzardDensity.light => 16,
    BlizzardDensity.storm => 34,
    BlizzardDensity.whiteout => 56,
  };

  int get streakCount => switch (this) {
    BlizzardDensity.light => 6,
    BlizzardDensity.storm => 14,
    BlizzardDensity.whiteout => 24,
  };
}

/// Status efek badai salju & embun beku kaca yang dapat diatur dari tab Settings.
class BlizzardController extends ChangeNotifier {
  bool _blizzard = true;
  bool _flakes = true;
  bool _streaks = true;
  BlizzardDensity _density = BlizzardDensity.storm;
  double _frost = 0.72;

  bool get blizzard => _blizzard;
  bool get flakes => _flakes;
  bool get streaks => _streaks;
  BlizzardDensity get density => _density;
  double get frost => _frost;

  set blizzard(bool value) {
    if (_blizzard == value) return;
    _blizzard = value;
    notifyListeners();
  }

  set flakes(bool value) {
    if (_flakes == value) return;
    _flakes = value;
    notifyListeners();
  }

  set streaks(bool value) {
    if (_streaks == value) return;
    _streaks = value;
    notifyListeners();
  }

  set density(BlizzardDensity value) {
    if (_density == value) return;
    _density = value;
    notifyListeners();
  }

  set frost(double value) {
    final next = value.clamp(0.0, 1.0).toDouble();
    if (_frost == next) return;
    _frost = next;
    notifyListeners();
  }
}
