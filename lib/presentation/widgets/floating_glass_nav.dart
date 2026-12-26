import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_text.dart';
import '../app_tabs.dart';

/// Rentang horizontal tepi kiri dan kanan indikator kapsul pada nav bar.
@immutable
class NavIndicatorRect {
  const NavIndicatorRect({required this.left, required this.right});

  final double left;
  final double right;

  double get width => right - left;
  double get center => (left + right) / 2;
}

/// Fungsi geometri murni untuk indikator kapsul dan aktivasi item nav bar.
abstract final class NavIndicatorGeometry {
  static const double horizontalInset = 4.0;
  static const double overshootPx = 4.0;
  static const double leadEndFraction = 0.65;
  static const double trailStartFraction = 0.10;

  static NavIndicatorRect slotRect({
    required int index,
    required double barWidth,
    required int itemCount,
  }) {
    if (barWidth <= 0 || itemCount <= 0) {
      return const NavIndicatorRect(left: 0, right: 0);
    }
    final clampedIndex = index.clamp(0, itemCount - 1);
    final slotWidth = barWidth / itemCount;
    final inset = math.min(horizontalInset, slotWidth / 4);
    final left = (clampedIndex * slotWidth + inset).clamp(0.0, barWidth);
    final right = ((clampedIndex + 1) * slotWidth - inset).clamp(
      left,
      barWidth,
    );
    return NavIndicatorRect(left: left, right: right);
  }

  static double slotCenter({
    required int index,
    required double barWidth,
    required int itemCount,
  }) {
    if (barWidth <= 0 || itemCount <= 0) return 0;
    final slotWidth = barWidth / itemCount;
    return (index.clamp(0, itemCount - 1) + 0.5) * slotWidth;
  }

  /// Menghitung tingkat aktivasi `[0, 1]` item berdasarkan kedekatan pusatnya
  /// terhadap pusat indikator saat ini.
  static double activation({
    required double itemCenter,
    required double indicatorCenter,
    required double slotWidth,
  }) {
    if (slotWidth <= 0) return 0;
    return (1.0 - (itemCenter - indicatorCenter).abs() / slotWidth).clamp(
      0.0,
      1.0,
    );
  }

  /// Menghitung tepi kiri dan kanan indikator dari posisi awal ke target pada
  /// progres `t` dalam `[0, 1]`. Tepi depan memakai `easeOutCubic` selesai di
  /// 65% dengan pantulan ~4 dp, dan tepi belakang memakai `easeInOutCubic`
  /// mulai di 10% hingga 100%.
  static NavIndicatorRect interpolateEdges({
    required double startLeft,
    required double startRight,
    required double targetLeft,
    required double targetRight,
    required double t,
    required double barWidth,
  }) {
    if (barWidth <= 0) {
      return const NavIndicatorRect(left: 0, right: 0);
    }
    final p = t.clamp(0.0, 1.0);
    if (p == 0.0) {
      final l = startLeft.clamp(0.0, barWidth);
      final r = startRight.clamp(l, barWidth);
      return NavIndicatorRect(left: l, right: r);
    }
    if (p == 1.0) {
      final l = targetLeft.clamp(0.0, barWidth);
      final r = targetRight.clamp(l, barWidth);
      return NavIndicatorRect(left: l, right: r);
    }

    final startCenter = (startLeft + startRight) / 2;
    final targetCenter = (targetLeft + targetRight) / 2;
    final deltaCenter = targetCenter - startCenter;

    if (deltaCenter.abs() < 0.001) {
      final l = lerpDouble(startLeft, targetLeft, p)!.clamp(0.0, barWidth);
      final r = lerpDouble(startRight, targetRight, p)!.clamp(l, barWidth);
      return NavIndicatorRect(left: l, right: r);
    }

    final movingRight = deltaCenter > 0;
    final startLead = movingRight ? startRight : startLeft;
    final targetLead = movingRight ? targetRight : targetLeft;
    final startTrail = movingRight ? startLeft : startRight;
    final targetTrail = movingRight ? targetLeft : targetRight;

    final leadDelta = (targetLead - startLead).abs();
    final effOvershoot = leadDelta < 1.0
        ? 0.0
        : math.min(overshootPx, leadDelta * 0.25);
    final dir = movingRight ? 1.0 : -1.0;
    final peakLead = (targetLead + dir * effOvershoot).clamp(0.0, barWidth);

    final double lead;
    if (p <= leadEndFraction) {
      final u = (p / leadEndFraction).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(u);
      lead = startLead + (peakLead - startLead) * eased;
    } else {
      final v = ((p - leadEndFraction) / (1.0 - leadEndFraction)).clamp(
        0.0,
        1.0,
      );
      final settled = Curves.easeInOutCubic.transform(v);
      lead = peakLead + (targetLead - peakLead) * settled;
    }

    final double trail;
    if (p <= trailStartFraction) {
      trail = startTrail;
    } else {
      final w = ((p - trailStartFraction) / (1.0 - trailStartFraction)).clamp(
        0.0,
        1.0,
      );
      final eased = Curves.easeInOutCubic.transform(w);
      trail = startTrail + (targetTrail - startTrail) * eased;
    }

    var left = (movingRight ? trail : lead).clamp(0.0, barWidth);
    var right = (movingRight ? lead : trail).clamp(0.0, barWidth);
    if (left > right) {
      final mid = ((left + right) / 2).clamp(0.0, barWidth);
      left = mid;
      right = mid;
    }
    return NavIndicatorRect(left: left, right: right);
  }

  /// Menghitung posisi tepi kiri & kanan untuk transisi antar indeks tab.
  static NavIndicatorRect forTabTransition({
    required int fromIndex,
    required int toIndex,
    required double progress,
    required double barWidth,
    int itemCount = 5,
  }) {
    final start = slotRect(
      index: fromIndex,
      barWidth: barWidth,
      itemCount: itemCount,
    );
    final target = slotRect(
      index: toIndex,
      barWidth: barWidth,
      itemCount: itemCount,
    );
    return interpolateEdges(
      startLeft: start.left,
      startRight: start.right,
      targetLeft: target.left,
      targetRight: target.right,
      t: progress,
      barWidth: barWidth,
    );
  }
}

/// Bottom navigation bar kaca melayang 5-tab dengan indikator kapsul elastis.
class FloatingGlassNav extends StatefulWidget {
  const FloatingGlassNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    this.orderBadgeCount = 0,
    this.jadwalBadgeCount = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final int orderBadgeCount;
  final int jadwalBadgeCount;

  static const double barHeight = 66;
  static const double horizontalMargin = 14;
  static const double bottomMargin = 10;

  static const _items = [
    (
      tab: AppTabs.beranda,
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: 'Beranda',
    ),
    (
      tab: AppTabs.stok,
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
      label: 'Stok',
    ),
    (
      tab: AppTabs.settings,
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Settings',
    ),
    (
      tab: AppTabs.order,
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: 'Order',
    ),
    (
      tab: AppTabs.jadwal,
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today,
      label: 'Jadwal',
    ),
  ];

  @override
  State<FloatingGlassNav> createState() => _FloatingGlassNavState();
}

class _FloatingGlassNavState extends State<FloatingGlassNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  int _toIndex = 0;
  int _reduceFromIndex = 0;
  bool _isReduceMotionFade = false;
  double? _fromLeftRatio;
  double? _fromRightRatio;
  double? _lastBarWidth;

  static int _slotIndexFor(int tab) {
  final items = FloatingGlassNav._items;
  final idx = items.indexWhere((item) => item.tab == tab);
  return idx >= 0 ? idx : tab.clamp(0, items.length - 1);
  }

  @override
  void initState() {
    super.initState();
    _toIndex = _slotIndexFor(widget.currentIndex);
    _reduceFromIndex = _toIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant FloatingGlassNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = _slotIndexFor(widget.currentIndex);
    if (nextIndex == _toIndex && oldWidget.currentIndex == widget.currentIndex) {
      return;
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _isReduceMotionFade = true;
      _reduceFromIndex = _toIndex;
      _toIndex = nextIndex;
      _fromLeftRatio = null;
      _fromRightRatio = null;
      _controller.duration = const Duration(milliseconds: 150);
      _controller.forward(from: 0);
      return;
    }

    _isReduceMotionFade = false;
    final w = _lastBarWidth ?? 350.0;
    final curTarget = NavIndicatorGeometry.slotRect(
      index: _toIndex,
      barWidth: w,
      itemCount: FloatingGlassNav._items.length,
    );
    final curStartLeft = _fromLeftRatio != null
        ? _fromLeftRatio! * w
        : curTarget.left;
    final curStartRight = _fromRightRatio != null
        ? _fromRightRatio! * w
        : curTarget.right;
    final curRect = _controller.isAnimating
        ? NavIndicatorGeometry.interpolateEdges(
            startLeft: curStartLeft,
            startRight: curStartRight,
            targetLeft: curTarget.left,
            targetRight: curTarget.right,
            t: _controller.value,
            barWidth: w,
          )
        : curTarget;

    _fromLeftRatio = curRect.left / w;
    _fromRightRatio = curRect.right / w;
    final prevIndex = _toIndex;
    _toIndex = nextIndex;
    _controller.duration = _durationFor(prevIndex, nextIndex);
    _controller.forward(from: 0);
  }

  Duration _durationFor(int fromIndex, int toIndex) {
    final distance = (toIndex - fromIndex).abs();
    return switch (distance) {
      <= 1 => const Duration(milliseconds: 480),
      2 => const Duration(milliseconds: 510),
      3 => const Duration(milliseconds: 535),
      _ => const Duration(milliseconds: 560),
    };
  }

  void _handleSelect(int index) {
    if (index == widget.currentIndex) return;
    HapticFeedback.selectionClick();
    widget.onSelect(index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final barRadius = BorderRadius.circular(FloatingGlassNav.barHeight / 2);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        FloatingGlassNav.horizontalMargin,
        0,
        FloatingGlassNav.horizontalMargin,
        bottomPad + FloatingGlassNav.bottomMargin,
      ),
      child: RepaintBoundary(
        child: Container(
          height: FloatingGlassNav.barHeight,
          decoration: BoxDecoration(
            borderRadius: barRadius,
            boxShadow: [
              BoxShadow(
                color: palette.navShadow,
                blurRadius: 28,
                offset: isDark ? Offset.zero : const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: barRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [palette.navGlassStart, palette.navGlassEnd],
                  ),
                  borderRadius: barRadius,
                  border: Border.all(color: palette.navBorder, width: 1),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final barWidth = constraints.maxWidth;
                    _lastBarWidth = barWidth;
                    final count = FloatingGlassNav._items.length;
                    final slotWidth = barWidth / count;

                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final targetRect = NavIndicatorGeometry.slotRect(
                          index: _toIndex,
                          barWidth: barWidth,
                          itemCount: count,
                        );

                        final bool fadingReduce =
                            _isReduceMotionFade && _controller.isAnimating;

                        final NavIndicatorRect activeRect;
                        if (fadingReduce || !_controller.isAnimating) {
                          activeRect = targetRect;
                        } else {
                          final startLeft =
                              (_fromLeftRatio ??
                                  (targetRect.left / barWidth)) *
                              barWidth;
                          final startRight =
                              (_fromRightRatio ??
                                  (targetRect.right / barWidth)) *
                              barWidth;
                          activeRect = NavIndicatorGeometry.interpolateEdges(
                            startLeft: startLeft,
                            startRight: startRight,
                            targetLeft: targetRect.left,
                            targetRight: targetRect.right,
                            t: _controller.value,
                            barWidth: barWidth,
                          );
                        }

                        final oldRect = fadingReduce
                            ? NavIndicatorGeometry.slotRect(
                                index: _reduceFromIndex,
                                barWidth: barWidth,
                                itemCount: count,
                              )
                            : null;

                        return Stack(
                          children: [
                            if (fadingReduce && oldRect != null)
                              Positioned(
                                left: oldRect.left,
                                width: oldRect.width,
                                top: 3,
                                bottom: 3,
                                child: Opacity(
                                  opacity: 1.0 - _controller.value,
                                  child: _IndicatorPill(palette: palette),
                                ),
                              ),
                            Positioned(
                              left: activeRect.left,
                              width: activeRect.width,
                              top: 3,
                              bottom: 3,
                              child: Opacity(
                                opacity: fadingReduce ? _controller.value : 1.0,
                                child: _IndicatorPill(palette: palette),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: List.generate(count, (i) {
                                final item = FloatingGlassNav._items[i];
                                final double t;
                                if (reduceMotion) {
                                  t = i == _toIndex ? 1.0 : 0.0;
                                } else {
                                  final itemCenter =
                                      NavIndicatorGeometry.slotCenter(
                                        index: i,
                                        barWidth: barWidth,
                                        itemCount: count,
                                      );
                                  t = NavIndicatorGeometry.activation(
                                    itemCenter: itemCenter,
                                    indicatorCenter: activeRect.center,
                                    slotWidth: slotWidth,
                                  );
                                }
                                final isActivated = t > 0.5;
                                final color = Color.lerp(
                                  palette.onSurfaceVariant,
                                  palette.navIconActive,
                                  t,
                                )!;

                                return Expanded(
                                  child: _NavBarItem(
                                    label: item.label,
                                    icon: item.icon,
                                    activeIcon: item.activeIcon,
                                    isActivated: isActivated,
                                    isSelected: item.tab == widget.currentIndex,
                                    color: color,
                                    reduceMotion: reduceMotion,
                                    badgeCount: item.tab == AppTabs.jadwal
                                        ? widget.jadwalBadgeCount
                                        : (item.tab == AppTabs.order
                                              ? widget.orderBadgeCount
                                              : 0),
                                    onTap: () => _handleSelect(item.tab),
                                  ),
                                );
                              }),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IndicatorPill extends StatelessWidget {
  const _IndicatorPill({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.navIndicatorTop, palette.navIndicatorBottom],
        ),
        border: Border.all(color: palette.navIndicatorBorder, width: 1),
        boxShadow: [BoxShadow(color: palette.navIndicatorGlow, blurRadius: 14)],
      ),
    );
  }
}

class _NavBarItem extends StatefulWidget {
  const _NavBarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isActivated,
    required this.isSelected,
    required this.color,
    required this.reduceMotion,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isActivated;
  final bool isSelected;
  final Color color;
  final bool reduceMotion;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  State<_NavBarItem> createState() => _NavBarItemState();
}

class _NavBarItemState extends State<_NavBarItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 1.18,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.18,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 50,
      ),
    ]).animate(_pulseController);
  }

  @override
  void didUpdateWidget(covariant _NavBarItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActivated &&
        widget.isActivated &&
        !widget.reduceMotion) {
      _pulseController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _setPressed(bool next) {
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final labelStyle = AppText.labelSm(context, color: widget.color).copyWith(
      fontWeight: widget.isActivated ? FontWeight.w700 : FontWeight.w500,
    );
    final badgeText = widget.badgeCount > 99 ? '99+' : '${widget.badgeCount}';
    final showBadge = widget.badgeCount > 0;
    final badgeDuration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: showBadge ? '${widget.label}, $badgeText aktif' : widget.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: widget.onTap,
        onTapDown: widget.reduceMotion ? null : (_) => _setPressed(true),
        onTapUp: widget.reduceMotion ? null : (_) => _setPressed(false),
        onTapCancel: widget.reduceMotion ? null : () => _setPressed(false),
        child: ExcludeSemantics(
          child: AnimatedScale(
            scale: (!widget.reduceMotion && _pressed) ? 0.92 : 1.0,
            duration: widget.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 80),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      ScaleTransition(
                        scale: _pulseScale,
                        child: Icon(
                          widget.isActivated ? widget.activeIcon : widget.icon,
                          size: 21,
                          color: widget.color,
                        ),
                      ),
                      Positioned(
                        top: -5,
                        right: -10,
                        child: IgnorePointer(
                          child: AnimatedScale(
                            scale: showBadge ? 1.0 : 0.0,
                            duration: badgeDuration,
                            curve: Curves.easeOutBack,
                            child: AnimatedOpacity(
                              opacity: showBadge ? 1.0 : 0.0,
                              duration: badgeDuration,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.aiBadgeRedBg,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: palette.surfaceLowest,
                                    width: 1.2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  badgeText,
                                  style: AppText.monoMd(
                                    context,
                                    color: palette.aiBadgeRedFg,
                                    size: 9.5,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.label,
                      style: labelStyle,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
