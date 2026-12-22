/// Klasifikasi tier warna & ritme blink untuk badge angka AssistiveTouch AI.
enum AiBadgeTier {
  none,
  neutral,
  yellow,
  red;

  static AiBadgeTier forCount(int count) {
    if (count <= 0) return AiBadgeTier.none;
    if (count <= 4) return AiBadgeTier.neutral;
    if (count <= 9) return AiBadgeTier.yellow;
    return AiBadgeTier.red;
  }

  static String formatCount(int count) {
    if (count <= 0) return '';
    if (count > 99) return '99+';
    return '$count';
  }

  static String semanticsValue(int count) {
    if (count <= 0) return '0 saran';
    if (forCount(count) == AiBadgeTier.red) {
      return '$count saran, perlu segera';
    }
    return '$count saran';
  }

  /// Durasi satu siklus penuh blink (naik + turun).
  Duration? get fullCycleDuration => switch (this) {
    AiBadgeTier.none => null,
    AiBadgeTier.neutral => const Duration(milliseconds: 2600),
    AiBadgeTier.yellow => const Duration(milliseconds: 2200),
    AiBadgeTier.red => const Duration(milliseconds: 1800),
  };

  /// Durasi setengah siklus untuk `AnimationController.repeat(reverse: true)`.
  Duration? get halfCycleDuration {
    final full = fullCycleDuration;
    if (full == null) return null;
    return Duration(milliseconds: full.inMilliseconds ~/ 2);
  }
}
