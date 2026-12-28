import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_text.dart';
import '../../state/blizzard_controller.dart';

/// Matriks saturasi untuk filter kaca (meniru `backdrop-filter: saturate()`).
List<double> saturationMatrix(double s) {
  const lumR = 0.2126;
  const lumG = 0.7152;
  const lumB = 0.0722;
  final sr = (1 - s) * lumR;
  final sg = (1 - s) * lumG;
  final sb = (1 - s) * lumB;
  return <double>[
    sr + s, sg, sb, 0, 0, //
    sr, sg + s, sb, 0, 0, //
    sr, sg, sb + s, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}

/// Filter monokrom untuk logo agar tampil bersih, netral, dan tidak colorful.
/// Latar gelap memakai perak dingin; latar terang memakai tinta navy lembut.
ColorFilter logoMonoFilter({required bool onDark}) {
  const r = 0.2126;
  const g = 0.7152;
  const b = 0.0722;
  final k = onDark ? 1.04 : 0.52;
  const tintR = 0.94;
  const tintG = 1.0;
  const tintB = 1.08;
  final bias = onDark ? 10.0 : 0.0;
  double lum(double w, double tint) => w * k * tint;
  return ColorFilter.matrix(<double>[
    lum(r, tintR), lum(g, tintR), lum(b, tintR), 0, bias, //
    lum(r, tintG), lum(g, tintG), lum(b, tintG), 0, bias, //
    lum(r, tintB), lum(g, tintB), lum(b, tintB), 0, bias, //
    0, 0, 0, 1, 0, //
  ]);
}

/// Menyediakan [BlizzardController] + animasi badai bersama ke seluruh subtree.
class BlizzardScope extends InheritedNotifier<BlizzardController> {
  const BlizzardScope({
    super.key,
    required this.config,
    this.animation,
    required super.child,
  }) : super(notifier: config);

  final BlizzardController config;
  final Animation<double>? animation;

  static BlizzardScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BlizzardScope>();
  }

  @override
  bool updateShouldNotify(covariant BlizzardScope oldWidget) {
    return oldWidget.config != config ||
        oldWidget.animation != animation ||
        super.updateShouldNotify(oldWidget);
  }
}

double _hash(int i, double salt) {
  final v = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

/// Menggambar radial gradient elips agar frost rim mengikuti bentuk kaca persegi
/// panjang tanpa memenuhi seluruh sudut.
void _drawEllipticalRadial(
  Canvas canvas,
  Size size,
  List<Color> colors,
  List<double> stops, {
  Alignment center = Alignment.center,
}) {
  if (size.isEmpty) return;
  canvas.save();
  canvas.translate(size.width / 2, size.height / 2);
  canvas.scale(
    math.max(size.width / 2, 0.001),
    math.max(size.height / 2, 0.001),
  );
  final paint = Paint()
    ..shader = RadialGradient(
      center: center,
      radius: 1.0,
      colors: colors,
      stops: stops,
    ).createShader(const Rect.fromLTWH(-1, -1, 2, 2));
  canvas.drawRect(const Rect.fromLTWH(-1, -1, 2, 2), paint);
  canvas.restore();
}

/// Latar langit badai salju di belakang kaca cair.
class _BlizzardStage extends StatelessWidget {
  const _BlizzardStage({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (isDark) {
      return const Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0A1B2D),
                  Color(0xFF123A5E),
                  Color(0xFF071521),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.2),
                radius: 1.0,
                colors: [
                  Color(0xCC225C93),
                  Color(0x66163F66),
                  Color(0x00122F4D),
                ],
                stops: [0.0, 0.62, 1.0],
              ),
            ),
          ),
        ],
      );
    }
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7CB2EC), Color(0xFFA8CFF5), Color(0xFF6FA2E2)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.44, -0.44),
              radius: 1.05,
              colors: [Color(0xB3DAECFF), Color(0x00DAECFF)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.48, 0.4),
              radius: 0.95,
              colors: [Color(0x8C4884D2), Color(0x004884D2)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.0, 0.0),
              radius: 1.1,
              colors: [Color(0x73A4CCF8), Color(0x00A4CCF8)],
            ),
          ),
        ),
      ],
    );
  }
}

class _SnowflakeSeed {
  const _SnowflakeSeed({
    required this.x,
    required this.y,
    required this.size,
    required this.blur,
    required this.alpha,
    required this.speed,
    required this.phase,
    required this.sway,
    required this.swayAmp,
  });

  final double x;
  final double y;
  final double size;
  final double blur;
  final double alpha;
  final double speed;
  final double phase;
  final double sway;
  final double swayAmp;
}

class _SnowStreakSeed {
  const _SnowStreakSeed({
    required this.y,
    required this.length,
    required this.thickness,
    required this.alpha,
    required this.speed,
    required this.phase,
  });

  final double y;
  final double length;
  final double thickness;
  final double alpha;
  final double speed;
  final double phase;
}

/// Lapisan partikel badai salju penuh layar (flake + wind streak) yang
/// mengambang di belakang seluruh panel kaca cair.
class BlizzardBackdrop extends StatefulWidget {
  const BlizzardBackdrop({super.key, this.config, this.animation});

  final BlizzardController? config;
  final Animation<double>? animation;

  @override
  State<BlizzardBackdrop> createState() => _BlizzardBackdropState();
}

class _BlizzardBackdropState extends State<BlizzardBackdrop>
    with SingleTickerProviderStateMixin {
  AnimationController? _internal;
  BlizzardController? _ownConfig;
  int _seedFlakes = -1;
  int _seedStreaks = -1;
  List<_SnowflakeSeed> _flakes = const [];
  List<_SnowStreakSeed> _streaks = const [];

  Animation<double> get _animation => widget.animation ?? _internal!;
  BlizzardController get _config =>
      widget.config ?? (_ownConfig ??= BlizzardController());

  @override
  void initState() {
    super.initState();
    if (widget.animation == null) {
      _internal = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 16),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctrl = _internal;
    if (ctrl == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      ctrl.stop();
      ctrl.value = 0.32;
    } else if (!ctrl.isAnimating) {
      ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _internal?.dispose();
    _ownConfig?.dispose();
    super.dispose();
  }

  void _ensureSeeds(BlizzardController config) {
    final flakeCount = config.flakes ? config.density.flakeCount : 0;
    final streakCount = config.streaks ? config.density.streakCount : 0;
    if (flakeCount != _seedFlakes) {
      _seedFlakes = flakeCount;
      final rng = math.Random(1337);
      _flakes = List<_SnowflakeSeed>.generate(flakeCount, (_) {
        return _SnowflakeSeed(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          size: 1.6 + rng.nextDouble() * 3.6,
          blur: rng.nextDouble() * 1.5,
          alpha: 0.35 + rng.nextDouble() * 0.55,
          speed: 3.6 + rng.nextDouble() * 5.4,
          phase: rng.nextDouble(),
          sway: rng.nextDouble() * math.pi * 2,
          swayAmp: 6 + rng.nextDouble() * 16,
        );
      }, growable: false);
    }
    if (streakCount != _seedStreaks) {
      _seedStreaks = streakCount;
      final rng = math.Random(4242);
      _streaks = List<_SnowStreakSeed>.generate(streakCount, (_) {
        return _SnowStreakSeed(
          y: rng.nextDouble(),
          length: 50 + rng.nextDouble() * 90,
          thickness: 1.2 + rng.nextDouble() * 1.6,
          alpha: 0.32 + rng.nextDouble() * 0.5,
          speed: 9 + rng.nextDouble() * 6,
          phase: rng.nextDouble(),
        );
      }, growable: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = _config;
    _ensureSeeds(config);
    return IgnorePointer(
      child: RepaintBoundary(
        child: ListenableBuilder(
          listenable: config,
          builder: (context, _) {
            if (!config.blizzard) {
              return _BlizzardStage(isDark: isDark);
            }
            return AnimatedBuilder(
              animation: _animation,
              builder: (context, _) {
                return CustomPaint(
                  foregroundPainter: _BlizzardPainter(
                    progress: _animation.value,
                    flakes: _flakes,
                    streaks: _streaks,
                    isDark: isDark,
                    palette: context.palette,
                  ),
                  child: _BlizzardStage(isDark: isDark),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _BlizzardPainter extends CustomPainter {
  _BlizzardPainter({
    required this.progress,
    required this.flakes,
    required this.streaks,
    required this.isDark,
    required this.palette,
  });

  final double progress;
  final List<_SnowflakeSeed> flakes;
  final List<_SnowStreakSeed> streaks;
  final bool isDark;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    // Napas badai: glow kutub yang menguat-mengecil perlahan.
    final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
    final glowAlpha = (isDark ? 0.10 : 0.16) + 0.05 * pulse;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.5),
        radius: 1.15,
        colors: [
          (isDark ? const Color(0xFFB9E3FF) : Colors.white).withValues(
            alpha: glowAlpha,
          ),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, glowPaint);

    final flakeFade = isDark ? 0.85 : 0.7;
    for (final f in flakes) {
      final p = (progress * f.speed + f.phase) % 1.0;
      final dx =
          (f.x + 0.14 - p * 0.34) * size.width +
          math.sin(p * math.pi * 2 + f.sway) * f.swayAmp;
      final dy = (-0.14 + p * 1.3) * size.height;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: f.alpha * flakeFade);
      if (f.blur > 0.15) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, f.blur);
      }
      canvas.drawCircle(Offset(dx, dy), f.size, paint);
    }

    for (final s in streaks) {
      final p = (progress * s.speed + s.phase) % 1.0;
      final x = (1.18 - p * 1.48) * size.width;
      final y = (s.y - 0.08 + p * 0.16) * size.height;
      final len = s.length;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(-0.24);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: s.alpha * (isDark ? 0.82 : 0.62)),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(-len / 2, -1, len, 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-len / 2, -s.thickness / 2, len, s.thickness),
          Radius.circular(s.thickness),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BlizzardPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.flakes != flakes ||
        oldDelegate.streaks != streaks ||
        oldDelegate.isDark != isDark ||
        oldDelegate.palette != palette;
  }
}

/// Gaya kaca cair: `ice` untuk panel konten, `storm` untuk header gelap.
enum LiquidGlassTone { ice, storm }

/// Permukaan liquid glass dengan backdrop blur + saturasi, isi gradient kaca,
/// sheen diagonal, fresnel rim, embun beku, dan salju lembut di dalam kaca.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(30)),
    this.blur = 22,
    this.padding = EdgeInsets.zero,
    this.frost = 0.72,
    this.sheenAlpha = 0.22,
    this.fillOpacity = 1.0,
    this.tone = LiquidGlassTone.ice,
    this.fillColors,
    this.borderColor,
    this.snowAnimation,
    this.snowDensity = BlizzardDensity.storm,
    this.snowEnabled = false,
    this.animateSnow = false,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final double blur;
  final EdgeInsetsGeometry padding;
  final double frost;
  final double sheenAlpha;
  final double fillOpacity;
  final LiquidGlassTone tone;
  final List<Color>? fillColors;
  final Color? borderColor;
  final Animation<double>? snowAnimation;
  final BlizzardDensity snowDensity;
  final bool snowEnabled;
  final bool animateSnow;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolved = borderRadius.resolve(Directionality.of(context));
    final snow = snowEnabled && snowAnimation != null;

    final body = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GlassFillPainter(
                borderRadius: resolved,
                isDark: isDark,
                palette: palette,
                tone: tone,
                fillOpacity: fillOpacity,
                sheenAlpha: sheenAlpha,
                frost: frost,
                fillColors: fillColors,
              ),
            ),
          ),
        ),
        if (snow)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: animateSnow
                    ? AnimatedBuilder(
                        animation: snowAnimation!,
                        builder: (context, _) => CustomPaint(
                          painter: _GlassSnowPainter(
                            progress: snowAnimation!.value,
                            density: snowDensity,
                            isDark: isDark,
                          ),
                        ),
                      )
                    : CustomPaint(
                        painter: _GlassSnowPainter(
                          progress: 0.37,
                          density: snowDensity,
                          isDark: isDark,
                        ),
                      ),
              ),
            ),
          ),
        Padding(padding: padding, child: child),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GlassRimPainter(
                borderRadius: resolved,
                isDark: isDark,
                palette: palette,
                tone: tone,
                frost: frost,
                borderColor: borderColor,
              ),
            ),
          ),
        ),
      ],
    );

    if (blur <= 0) {
      return ClipRRect(borderRadius: resolved, child: body);
    }
    final filter = ui.ImageFilter.compose(
      outer: ColorFilter.matrix(saturationMatrix(isDark ? 1.35 : 1.6)),
      inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
    );
    return ClipRRect(
      borderRadius: resolved,
      child: BackdropFilter(filter: filter, child: body),
    );
  }
}

class _GlassFillPainter extends CustomPainter {
  _GlassFillPainter({
    required this.borderRadius,
    required this.isDark,
    required this.palette,
    required this.tone,
    required this.fillOpacity,
    required this.sheenAlpha,
    required this.frost,
    required this.fillColors,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final AppPalette palette;
  final LiquidGlassTone tone;
  final double fillOpacity;
  final double sheenAlpha;
  final double frost;
  final List<Color>? fillColors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);
    canvas.save();
    canvas.clipRRect(rrect);

    final List<Color> colors;
    if (fillColors != null && fillColors!.isNotEmpty) {
      colors = fillColors!.length == 1
          ? [fillColors!.first, fillColors!.first]
          : fillColors!;
    } else if (tone == LiquidGlassTone.storm) {
      colors = [
        palette.headerBg.withValues(alpha: 0.93),
        Color.lerp(
          palette.headerBg,
          palette.headerControlBg,
          0.55,
        )!.withValues(alpha: 0.9),
        palette.headerControlBg.withValues(alpha: 0.95),
      ];
    } else if (isDark) {
      colors = [
        Colors.white.withValues(alpha: 0.15 * fillOpacity),
        Colors.white.withValues(alpha: 0.05 * fillOpacity),
        const Color(0xFF9ED4FF).withValues(alpha: 0.11 * fillOpacity),
      ];
    } else {
      colors = [
        Colors.white.withValues(alpha: 0.64 * fillOpacity),
        Colors.white.withValues(alpha: 0.3 * fillOpacity),
        Colors.white.withValues(alpha: 0.46 * fillOpacity),
      ];
    }
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
        stops: colors.length == 3 ? const [0.0, 0.48, 1.0] : null,
      ).createShader(rect);
    canvas.drawRect(rect, fillPaint);

    // Sheen radial lembut dari arah cahaya kiri-atas.
    final sheenScale = (sheenAlpha / 0.22).clamp(0.2, 2.0);
    final sheen = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.75),
        radius: 1.05,
        colors: [
          Colors.white.withValues(
            alpha: (isDark ? 0.14 : 0.28) * sheenScale,
          ),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, sheen);

    // Glass sheen diagonal (referensi `.glass-sheen`).
    final band = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-1, -0.7),
        end: const Alignment(1, 0.7),
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: isDark ? 0.1 : 0.22),
          Colors.white.withValues(alpha: isDark ? 0.03 : 0.08),
          Colors.transparent,
        ],
        stops: const [0.16, 0.42, 0.56, 0.86],
      ).createShader(rect);
    canvas.drawRect(rect, band);

    if (frost > 0.01) {
      _drawEllipticalRadial(
        canvas,
        size,
        [
          Colors.transparent,
          Colors.transparent,
          const Color(0xFFDCF4FF).withValues(alpha: 0.3 * frost),
          Colors.white.withValues(alpha: 0.46 * frost),
        ],
        const [0.0, 0.6, 0.86, 1.0],
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassFillPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.palette != palette ||
        oldDelegate.tone != tone ||
        oldDelegate.fillOpacity != fillOpacity ||
        oldDelegate.sheenAlpha != sheenAlpha ||
        oldDelegate.frost != frost ||
        oldDelegate.fillColors != fillColors;
  }
}

class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({
    required this.borderRadius,
    required this.isDark,
    required this.palette,
    required this.tone,
    required this.frost,
    required this.borderColor,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final AppPalette palette;
  final LiquidGlassTone tone;
  final double frost;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    final border = borderColor ??
        (tone == LiquidGlassTone.storm
            ? Colors.white.withValues(alpha: 0.24)
            : (isDark
                  ? Colors.white.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.8)));
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          border,
          border.withValues(alpha: border.a * 0.35),
          border.withValues(alpha: border.a * 0.6),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.75), outerPaint);

    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.36 : 0.85),
          Colors.white.withValues(alpha: 0.06),
          const Color(0xFFCBE7FF).withValues(alpha: isDark ? 0.12 : 0.32),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2.0), innerPaint);

    if (frost > 0.01) {
      // Pita embun beku lembut di sepanjang tepi kaca.
      final frostGlow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..color = Colors.white.withValues(
          alpha: (isDark ? 0.07 : 0.12) * frost,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawRRect(rrect.deflate(3.0), frostGlow);

      // Kristal es radial di tepi dalam (referensi frost rim).
      final ticks = 46;
      final edgeInset = math.min(2.0, size.shortestSide * 0.1);
      for (var i = 0; i < ticks; i++) {
        final angle =
            (i / ticks) * math.pi * 2 + (_hash(i, 31.7) - 0.5) * 0.07;
        final ox = size.width / 2 + math.cos(angle) * (size.width / 2 - edgeInset);
        final oy = size.height / 2 + math.sin(angle) * (size.height / 2 - edgeInset);
        final len =
            (0.035 + _hash(i, 33.1) * 0.055) *
            size.shortestSide *
            (0.5 + frost);
        final tickPaint = Paint()
          ..color = Colors.white.withValues(
            alpha: (0.1 + _hash(i, 35.3) * 0.14) * frost,
          )
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(ox, oy),
          Offset(ox - math.cos(angle) * len, oy - math.sin(angle) * len),
          tickPaint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.palette != palette ||
        oldDelegate.tone != tone ||
        oldDelegate.frost != frost ||
        oldDelegate.borderColor != borderColor;
  }
}

class _GlassSnowPainter extends CustomPainter {
  _GlassSnowPainter({
    required this.progress,
    required this.density,
    required this.isDark,
  });

  final double progress;
  final BlizzardDensity density;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final count = math.max(4, density.flakeCount ~/ 4);
    for (var i = 0; i < count; i++) {
      final phase = _hash(i, 41.3);
      final speed = 1.4 + _hash(i, 43.7) * 2.2;
      final radius = 1.1 + _hash(i, 45.1) * 2.6;
      final alpha = 0.14 + _hash(i, 47.9) * 0.26;
      final blur = _hash(i, 49.3) * 1.2;
      final x0 = _hash(i, 51.7);
      final sway = _hash(i, 53.1) * math.pi * 2;
      final p = (progress * speed + phase) % 1.0;
      final dx =
          (x0 + 0.08 - p * 0.22) * size.width +
          math.sin(p * math.pi * 2 + sway) * 10;
      final dy = (-0.1 + p * 1.2) * size.height;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: alpha * (isDark ? 0.9 : 0.7));
      if (blur > 0.2) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      }
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassSnowPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.density != density ||
        oldDelegate.isDark != isDark;
  }
}

/// Varian permukaan tombol snowstorm liquid glass.
enum SnowstormVariant { filled, tonal, outlined, text, icon, chip, chipSelected }

double _variantStrength(SnowstormVariant variant) {
  return switch (variant) {
    SnowstormVariant.filled => 1.0,
    SnowstormVariant.tonal => 0.9,
    SnowstormVariant.outlined => 0.82,
    SnowstormVariant.text => 0.5,
    SnowstormVariant.icon => 0.55,
    SnowstormVariant.chip => 0.72,
    SnowstormVariant.chipSelected => 0.92,
  };
}

bool _variantHasSnow(SnowstormVariant variant) => variant != SnowstormVariant.icon;

/// Permukaan animasi tombol ala "Snowstorm Liquid Glass Button":
/// sheen mengikuti pointer, timbunan kaca gelap saat aktif, frost rim,
/// badai salju mini di dalam tombol, spark berputar di tepi, dan scale saat ditekan.
///
/// Dipakai sebagai `ButtonStyle.backgroundBuilder` agar semua tombol Material
/// (Filled, Tonal, Outlined, Text, Icon, Segmented) mendapat animasi yang sama.
class SnowstormButtonSurface extends StatefulWidget {
  const SnowstormButtonSurface({
    super.key,
    required this.states,
    required this.variant,
    required this.child,
    this.baseFill,
    this.baseBorder,
    this.borderRadius,
  });

  final Set<WidgetState> states;
  final SnowstormVariant variant;
  final Widget child;
  final List<Color>? baseFill;
  final Color? baseBorder;
  final BorderRadiusGeometry? borderRadius;

  @override
  State<SnowstormButtonSurface> createState() => _SnowstormButtonSurfaceState();
}

class _SnowstormButtonSurfaceState extends State<SnowstormButtonSurface>
    with TickerProviderStateMixin {
  late final AnimationController _activeController;
  AnimationController? _snowController;
  final ValueNotifier<Offset> _pointer = ValueNotifier(
    const Offset(0.5, 0.3),
  );
  bool _wantActive = false;
  bool _pressed = false;

  bool _isActiveState(Set<WidgetState> states) {
    return states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused) ||
        states.contains(WidgetState.pressed);
  }

  @override
  void initState() {
    super.initState();
    _wantActive = _isActiveState(widget.states);
    _pressed = widget.states.contains(WidgetState.pressed);
    _activeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: _wantActive ? 1.0 : 0.0,
    )..addStatusListener(_onActiveStatus);
    if (_wantActive) {
      _snowController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2600),
      )..repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _activeController.value = _wantActive ? 1.0 : 0.0;
      _stopSnow();
    }
  }

  @override
  void didUpdateWidget(covariant SnowstormButtonSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextActive = _isActiveState(widget.states);
    _pressed = widget.states.contains(WidgetState.pressed);
    if (nextActive != _wantActive) {
      _wantActive = nextActive;
      final reduce = MediaQuery.disableAnimationsOf(context);
      if (reduce) {
        _activeController.value = _wantActive ? 1.0 : 0.0;
      } else if (_wantActive) {
        _activeController.forward();
      } else {
        _activeController.reverse();
      }
    }
    _syncSnow();
  }

  void _onActiveStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_wantActive) {
      _stopSnow();
    }
  }

  void _syncSnow() {
    if (!_wantActive || !_variantHasSnow(widget.variant)) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final ctrl = _snowController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (!ctrl.isAnimating) ctrl.repeat();
  }

  void _stopSnow() {
    final ctrl = _snowController;
    if (ctrl != null && ctrl.isAnimating) ctrl.stop();
  }

  void _updatePointer(Offset local) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    final nx = (local.dx / box.size.width).clamp(0.0, 1.0);
    final ny = (local.dy / box.size.height).clamp(0.0, 1.0);
    _pointer.value = Offset(nx.toDouble(), ny.toDouble());
  }

  @override
  void dispose() {
    _activeController.removeStatusListener(_onActiveStatus);
    _activeController.dispose();
    _snowController?.dispose();
    _pointer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pressed = widget.states.contains(WidgetState.pressed);
    final resolved = (widget.borderRadius ??
            const BorderRadius.all(Radius.circular(999)))
        .resolve(Directionality.of(context));

    final listenables = <Listenable>[
      _activeController,
      _pointer,
      if (_snowController != null) _snowController!,
    ];

    return MouseRegion(
      opaque: false,
      onHover: (event) => _updatePointer(event.localPosition),
      onExit: (_) => _pointer.value = const Offset(0.5, 0.3),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) => _updatePointer(event.localPosition),
        onPointerMove: (event) => _updatePointer(event.localPosition),
        child: AnimatedScale(
          scale: (!reduceMotion && pressed) ? 0.96 : 1.0,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedBuilder(
            animation: Listenable.merge(listenables),
            builder: (context, child) {
              final active = _activeController.value;
              final snowPhase = _snowController?.value ?? 0.0;
              final pointer = _pointer.value;
              return Stack(
                fit: StackFit.passthrough,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SnowstormFillPainter(
                          variant: widget.variant,
                          active: active,
                          pressed: pressed || _pressed,
                          pointer: pointer,
                          snowPhase: snowPhase,
                          palette: palette,
                          isDark: isDark,
                          borderRadius: resolved,
                          baseFill: widget.baseFill,
                          baseBorder: widget.baseBorder,
                        ),
                      ),
                    ),
                  ),
                  child!,
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SnowstormOverlayPainter(
                          variant: widget.variant,
                          active: active,
                          snowPhase: snowPhase,
                          palette: palette,
                          isDark: isDark,
                          borderRadius: resolved,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _SnowstormFillPainter extends CustomPainter {
  _SnowstormFillPainter({
    required this.variant,
    required this.active,
    required this.pressed,
    required this.pointer,
    required this.snowPhase,
    required this.palette,
    required this.isDark,
    required this.borderRadius,
    required this.baseFill,
    required this.baseBorder,
  });

  final SnowstormVariant variant;
  final double active;
  final bool pressed;
  final Offset pointer;
  final double snowPhase;
  final AppPalette palette;
  final bool isDark;
  final BorderRadius borderRadius;
  final List<Color>? baseFill;
  final Color? baseBorder;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);
    canvas.save();
    canvas.clipRRect(rrect);

    if (baseFill != null && baseFill!.isNotEmpty) {
      final basePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: baseFill!.length == 1
              ? [baseFill!.first, baseFill!.first]
              : baseFill!,
        ).createShader(rect);
      canvas.drawRect(rect, basePaint);
      if (baseBorder != null) {
        canvas.drawRRect(
          rrect.deflate(0.65),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25
            ..color = baseBorder!,
        );
      }
    }

    final t = active.clamp(0.0, 1.0);
    final strength = _variantStrength(variant);
    if (t <= 0.002) {
      canvas.restore();
      return;
    }

    final darkWash =
        variant == SnowstormVariant.filled ||
        variant == SnowstormVariant.chipSelected;

    // Timbunan kaca biru gelap ala state aktif Liquid Glass.
    if (darkWash) {
      final wash = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF10375B).withValues(alpha: 0.30 * t),
            const Color(0xFF071B2E).withValues(alpha: 0.36 * t),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, wash);
    }

    // Sheen radial mengikuti posisi pointer (`--mx`, `--my`).
    final sheen = Paint()
      ..shader = RadialGradient(
        center: Alignment(pointer.dx * 2 - 1, pointer.dy * 2 - 1),
        radius: 0.92,
        colors: [
          Colors.white.withValues(
            alpha: (pressed ? 0.46 : 0.36) * t * strength,
          ),
          Colors.white.withValues(alpha: 0.12 * t * strength),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, sheen);

    // Pita sheen diagonal.
    final band = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(-1, -0.7),
        end: const Alignment(1, 0.7),
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: 0.18 * t * strength + 0.04),
          Colors.white.withValues(alpha: 0.06 * t),
          Colors.transparent,
        ],
        stops: const [0.12, 0.42, 0.58, 0.9],
      ).createShader(rect);
    canvas.drawRect(rect, band);

    // Kabut salju yang bergerak perlahan di dalam kaca.
    final mist = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          -0.55 + 0.3 * math.sin(snowPhase * math.pi * 2),
          0.15,
        ),
        radius: 0.85,
        colors: [
          const Color(0xFFDDF4FF).withValues(alpha: 0.2 * t * strength),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, mist);

    // Frost rim: tepi kaca membeku saat aktif.
    _drawEllipticalRadial(
      canvas,
      size,
      [
        Colors.transparent,
        Colors.transparent,
        const Color(0xFFDCF4FF).withValues(alpha: 0.30 * t * strength),
        Colors.white.withValues(alpha: 0.42 * t * strength),
      ],
      const [0.0, 0.62, 0.86, 1.0],
    );

    _paintButtonBlizzard(canvas, size, rect, t, strength);
    canvas.restore();
  }

  void _paintButtonBlizzard(
    Canvas canvas,
    Size size,
    Rect rect,
    double t,
    double strength,
  ) {
    final maxDots = switch (variant) {
      SnowstormVariant.filled ||
      SnowstormVariant.chipSelected => 18,
      SnowstormVariant.tonal ||
      SnowstormVariant.outlined => 14,
      SnowstormVariant.chip => 10,
      SnowstormVariant.text => 7,
      SnowstormVariant.icon => 0,
    };
    if (maxDots <= 0) return;

    final area = size.width * size.height;
    final dots = math.min(
      maxDots,
      math.max(4, (area / 2400).round()),
    );
    final alphaBase = (0.50 + 0.4 * t) * strength;
    final progress = snowPhase <= 0 ? 0.4 : snowPhase;

    for (var i = 0; i < dots; i++) {
      final speed = 1.5 + _hash(i, 1.3) * 2.3;
      final phase = _hash(i, 2.7);
      final p = (progress * speed + phase) % 1.0;
      final x =
          (0.08 + _hash(i, 4.1) * 1.16 - p * 1.22) * size.width;
      final y =
          (-0.16 + _hash(i, 5.9) * 0.5 + p * 0.86) * size.height;
      final radius = (0.9 + _hash(i, 7.3) * 1.7) * (0.7 + 0.3 * strength);
      final paint = Paint()
        ..color = Colors.white.withValues(
          alpha: alphaBase * (0.35 + _hash(i, 8.7) * 0.6),
        );
      if (radius > 1.8) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9);
      }
      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    final streakCount = math.min(5, math.max(1, (dots / 4).round()));
    for (var i = 0; i < streakCount; i++) {
      final speed = 2.4 + _hash(i, 3.3) * 2.0;
      final p = (_hash(i, 6.1) + progress * speed) % 1.0;
      final x = (1.28 - p * 1.72) * size.width;
      final y =
          (-0.1 + _hash(i, 9.7) + p * 0.35) * size.height;
      final len = (0.2 + _hash(i, 11.3) * 0.28) * size.width;
      final thick = 0.9 + _hash(i, 12.9) * 0.9;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(-0.22);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.7 * alphaBase),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(-len / 2, -thick, len, thick * 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-len / 2, -thick / 2, len, thick),
          Radius.circular(thick),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SnowstormFillPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.active != active ||
        oldDelegate.pressed != pressed ||
        oldDelegate.pointer != pointer ||
        oldDelegate.snowPhase != snowPhase ||
        oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.baseFill != baseFill ||
        oldDelegate.baseBorder != baseBorder;
  }
}

class _SnowstormOverlayPainter extends CustomPainter {
  _SnowstormOverlayPainter({
    required this.variant,
    required this.active,
    required this.snowPhase,
    required this.palette,
    required this.isDark,
    required this.borderRadius,
  });

  final SnowstormVariant variant;
  final double active;
  final double snowPhase;
  final AppPalette palette;
  final bool isDark;
  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);
    final t = active.clamp(0.0, 1.0);
    final strength = _variantStrength(variant);
    canvas.save();
    canvas.clipRRect(rrect);

    // Rim specular: kaca terang di atas, biru es di bawah.
    final spec = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(
            alpha: isDark ? 0.28 + 0.35 * t : 0.55 + 0.3 * t,
          ),
          Colors.white.withValues(alpha: 0.05),
          const Color(0xFFCDEBFF).withValues(alpha: 0.3 + 0.35 * t),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(1.6), spec);

    if (t > 0.01) {
      const rimColor = Color(0xFFE6F7FF);
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = rimColor.withValues(alpha: 0.55 * t * strength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
      canvas.drawRRect(rrect.deflate(1.4), glow);
      canvas.drawRRect(
        rrect.deflate(1.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = rimColor.withValues(alpha: 0.75 * t * strength),
      );

      // Kristal es di tepi (frost rim).
      final ticks = 34;
      final inset = math.min(2.0, size.shortestSide * 0.12);
      for (var i = 0; i < ticks; i++) {
        final angle =
            (i / ticks) * math.pi * 2 + (_hash(i, 20.1) - 0.5) * 0.06;
        final ox =
            size.width / 2 + math.cos(angle) * (size.width / 2 - inset);
        final oy =
            size.height / 2 + math.sin(angle) * (size.height / 2 - inset);
        final len =
            (0.05 + _hash(i, 21.7) * 0.07) *
            size.shortestSide *
            (0.6 + 0.8 * t);
        final tickPaint = Paint()
          ..color = Colors.white.withValues(
            alpha: (0.12 + _hash(i, 23.3) * 0.16) * t * strength,
          )
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(ox, oy),
          Offset(ox - math.cos(angle) * len, oy - math.sin(angle) * len),
          tickPaint,
        );
      }

      // Spark berputar di sepanjang rim (referensi `.spark`).
      final phase = snowPhase <= 0 ? 0.3 : snowPhase;
      final path = Path()..addRRect(rrect.deflate(1.8));
      for (final metric in path.computeMetrics()) {
        final total = metric.length;
        if (total <= 0) continue;
        final head = (phase * total) % total;
        final tangent = metric.getTangentForOffset(head);
        if (tangent == null) continue;
        final pos = tangent.position;
        final vec = tangent.vector;
        final glintPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * t * strength)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4);
        canvas.drawLine(pos - vec * 16, pos + vec * 16, glintPaint);
        canvas.drawCircle(
          pos,
          2.0,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.9 * t * strength)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SnowstormOverlayPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.active != active ||
        oldDelegate.snowPhase != snowPhase ||
        oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.borderRadius != borderRadius;
  }
}

/// Pembungkus tombol kustom berbasis [InkWell] dengan animasi snowstorm yang
/// sama seperti tombol Material.
class SnowstormPressable extends StatefulWidget {
  const SnowstormPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.variant = SnowstormVariant.tonal,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.baseFill,
    this.baseBorder,
    this.semanticsLabel,
    this.semanticsSelected,
    this.onHighlightChanged,
  });

  final Widget child;
  final VoidCallback? onTap;
  final SnowstormVariant variant;
  final BorderRadiusGeometry borderRadius;
  final List<Color>? baseFill;
  final Color? baseBorder;
  final String? semanticsLabel;
  final bool? semanticsSelected;
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<SnowstormPressable> createState() => _SnowstormPressableState();
}

class _SnowstormPressableState extends State<SnowstormPressable> {
  final WidgetStatesController _states = WidgetStatesController();
  bool _lastHighlight = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStatesChanged);
  }

  void _onStatesChanged() {
    final states = _states.value;
    final highlight =
        states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused);
    if (highlight == _lastHighlight) return;
    _lastHighlight = highlight;
    widget.onHighlightChanged?.call(highlight);
  }

  @override
  void dispose() {
    _states.removeListener(_onStatesChanged);
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolved = widget.borderRadius.resolve(Directionality.of(context));
    final shape = RoundedRectangleBorder(borderRadius: resolved);
    return Semantics(
      button: true,
      label: widget.semanticsLabel,
      selected: widget.semanticsSelected,
      child: AnimatedBuilder(
        animation: _states,
        builder: (context, _) {
          return SnowstormButtonSurface(
            states: _states.value,
            variant: widget.variant,
            borderRadius: resolved,
            baseFill: widget.baseFill,
            baseBorder: widget.baseBorder,
            child: Material(
              color: Colors.transparent,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                splashFactory: NoSplash.splashFactory,
                customBorder: shape,
                statesController: _states,
                onTap: widget.onTap,
                child: widget.child,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Chip filter kaca cair (pengganti chip lama di tab Stok & Order).
class LiquidChip extends StatelessWidget {
  const LiquidChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Color> fill;
    final Color border;
    final Color textColor;
    if (selected) {
      fill = [palette.primary, palette.primaryContainer];
      border = Colors.white.withValues(alpha: 0.35);
      textColor = palette.onPrimary;
    } else {
      fill = isDark
          ? [
              Colors.white.withValues(alpha: 0.12),
              Colors.white.withValues(alpha: 0.05),
            ]
          : [
              Colors.white.withValues(alpha: 0.62),
              Colors.white.withValues(alpha: 0.38),
            ];
      border = isDark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.72);
      textColor = palette.onSurface;
    }

    return SnowstormPressable(
      onTap: onTap,
      variant: selected
          ? SnowstormVariant.chipSelected
          : SnowstormVariant.chip,
      baseFill: fill,
      baseBorder: border,
      semanticsLabel: label,
      semanticsSelected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(
          label,
          style: AppText.labelMd(context, color: textColor),
        ),
      ),
    );
  }
}

/// Saklar iOS liquid glass (referensi `.ios-switch`).
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return Semantics(
      button: true,
      toggled: value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: SizedBox(
          width: 46,
          height: 27,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: 46,
                height: 27,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: value
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF38BDF8), Color(0xFF0EA5E9)],
                        )
                      : const LinearGradient(
                          colors: [Color(0x4D8296AE), Color(0x4D8296AE)],
                        ),
                  border: Border.all(
                    color: value
                        ? Colors.white.withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: 0.55),
                    width: 1,
                  ),
                  boxShadow: [
                    if (value)
                      BoxShadow(
                        color: palette.accent.withValues(alpha: 0.38),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    const BoxShadow(
                      color: Color(0x240F2038),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              AnimatedPositioned(
                duration: duration,
                curve: Curves.easeOutBack,
                left: value ? 21 : 2,
                top: 2,
                child: Container(
                  width: 23,
                  height: 23,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFFFFF), Color(0xFFF1F6FB)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x380F2038),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                      BoxShadow(color: Color(0xE6FFFFFF), blurRadius: 1),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented control kaca (referensi `.segmented-control`).
class LiquidSegmented<T> extends StatelessWidget {
  const LiquidSegmented({
    super.key,
    required this.items,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
    this.semanticsLabel,
  });

  final List<T> items;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final selectedIndex = math.max(0, items.indexOf(selected));

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : palette.surfaceVariant.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.55),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140F2038),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final n = items.length;
            final segmentWidth = constraints.maxWidth / n;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  left: selectedIndex * segmentWidth,
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? [
                                Colors.white.withValues(alpha: 0.22),
                                Colors.white.withValues(alpha: 0.10),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.92),
                                Colors.white.withValues(alpha: 0.74),
                              ],
                      ),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.26)
                            : Colors.white.withValues(alpha: 0.9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: palette.accent.withValues(alpha: 0.20),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final item in items)
                      Expanded(
                        child: SnowstormPressable(
                          onTap: () => onChanged(item),
                          variant: SnowstormVariant.text,
                          semanticsLabel: labelOf(item),
                          semanticsSelected: item == selected,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                style: AppText.labelMd(
                                  context,
                                  color: item == selected
                                      ? (isDark
                                            ? palette.onSurface
                                            : palette.primary)
                                      : palette.onSurfaceVariant,
                                ).copyWith(fontWeight: FontWeight.w700),
                                child: Text(
                                  labelOf(item),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
