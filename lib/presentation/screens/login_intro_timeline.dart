import 'package:flutter/animation.dart';

/// Jadwal animasi masuk layar login (total 2000 ms, dimainkan sekali).
abstract final class LoginIntroTimeline {
  static const int totalDurationMs = 2000;
  static const Duration totalDuration = Duration(milliseconds: totalDurationMs);

  static const int headerStartMs = 0;
  static const int headerEndMs = 450;

  static const int cardStartMs = 0;
  static const int cardEndMs = 500;

  static const int logoStartMs = 100;
  static const int logoEndMs = 750;

  static const int haloStartMs = 750;
  static const int haloFirstEndMs = 1800;
  static const int haloSecondDelayMs = 200;
  static const int haloSecondStartMs = haloStartMs + haloSecondDelayMs;
  static const int haloEndMs = 2000;

  static const int titleStartMs = 900;
  static const int titleEndMs = 1300;

  static const int subtitleStartMs = 1050;
  static const int subtitleEndMs = 1550;

  static Interval interval(int startMs, int endMs, Curve curve) {
    return Interval(
      startMs / totalDurationMs,
      endMs / totalDurationMs,
      curve: curve,
    );
  }

  static final Interval header = interval(
    headerStartMs,
    headerEndMs,
    Curves.easeOutCubic,
  );
  static final Interval card = interval(
    cardStartMs,
    cardEndMs,
    Curves.easeOutCubic,
  );
  static final Interval logo = interval(
    logoStartMs,
    logoEndMs,
    Curves.easeOutBack,
  );
  static final Interval haloFirst = interval(
    haloStartMs,
    haloFirstEndMs,
    Curves.easeOut,
  );
  static final Interval haloSecond = interval(
    haloSecondStartMs,
    haloEndMs,
    Curves.easeOut,
  );
  static final Interval title = interval(
    titleStartMs,
    titleEndMs,
    Curves.easeOutCubic,
  );
  static final Interval subtitle = interval(
    subtitleStartMs,
    subtitleEndMs,
    Curves.easeOut,
  );

  static List<Interval> get allIntervals => [
    header,
    card,
    logo,
    haloFirst,
    haloSecond,
    title,
    subtitle,
  ];
}
