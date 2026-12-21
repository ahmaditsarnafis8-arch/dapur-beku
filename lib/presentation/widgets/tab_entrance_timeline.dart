import 'package:flutter/animation.dart';

/// Jadwal dan konstanta murni untuk animasi masuk tab pada `AppShell`.
abstract final class TabEntranceTimeline {
  static const int pageDurationMs = 520;
  static const int staggerStepMs = 60;
  static const int staggerItemDurationMs = 460;
  static const int maxStaggeredItems = 6;

  /// Total durasi animasi (<= 900 ms untuk seluruh 6 elemen stagger).
  static const int totalDurationMs =
      (maxStaggeredItems - 1) * staggerStepMs + staggerItemDurationMs;

  static const Duration totalDuration = Duration(milliseconds: totalDurationMs);

  static const double pageSlideOffsetPx = 24.0;
  static const double pageScaleBegin = 0.985;
  static const double staggerItemOffsetYPx = 14.0;

  static Interval interval(int startMs, int endMs, Curve curve) {
    return Interval(
      startMs / totalDurationMs,
      endMs / totalDurationMs,
      curve: curve,
    );
  }

  static final Interval pageFade = interval(
    0,
    pageDurationMs,
    Curves.easeOutCubic,
  );

  static final Interval pageMotion = interval(
    0,
    pageDurationMs,
    Curves.easeOutQuart,
  );

  static Interval staggerItem(int index) {
    final safeIndex = index.clamp(0, maxStaggeredItems - 1);
    final startMs = safeIndex * staggerStepMs;
    final endMs = (startMs + staggerItemDurationMs).clamp(
      startMs,
      totalDurationMs,
    );
    return interval(startMs, endMs, Curves.easeOutCubic);
  }

  /// Pergeseran horizontal awal dalam dp berdasarkan arah perpindahan tab.
  /// `direction > 0`: dari kanan ke tengah; `direction < 0`: dari kiri; `0`: tanpa geser horizontal.
  static double pageInitialOffsetX(int direction) {
    if (direction > 0) return pageSlideOffsetPx;
    if (direction < 0) return -pageSlideOffsetPx;
    return 0.0;
  }

  static List<Interval> get allIntervals => [
    pageFade,
    pageMotion,
    for (var i = 0; i < maxStaggeredItems; i++) staggerItem(i),
  ];
}
