import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../state/app_controller.dart';
import 'ai_badge_tier.dart';

export 'ai_badge_tier.dart';

/// Tanda merek FrostBot untuk orb Asisten AI (ikon salju + percikan AI).
class FrostBotMark extends StatelessWidget {
  const FrostBotMark({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.palette.headerOn;
    return SizedBox(
      width: 34,
      height: 34,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(Icons.ac_unit, color: fg, size: 26),
          Positioned(
            top: 1,
            right: 0,
            child: Icon(Icons.auto_awesome, color: fg, size: 13),
          ),
        ],
      ),
    );
  }
}

/// Tombol AssistiveTouch Agent AI melayang + sheet "Arahan Agent AI" (dari Stitch).
class AiAssistiveButton extends StatefulWidget {
  const AiAssistiveButton({
    super.key,
    required this.controller,
    required this.onNavigateTab,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;

  @override
  State<AiAssistiveButton> createState() => _AiAssistiveButtonState();
}

class _AiAssistiveButtonState extends State<AiAssistiveButton>
    with TickerProviderStateMixin {
  AnimationController? _pulseController;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulseController();
  }

  @override
  void didUpdateWidget(covariant AiAssistiveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
    _syncPulseController();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _syncPulseController();
    setState(() {});
  }

  void _syncPulseController() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final shouldPulse = widget.controller.aiInsightCount > 0 && !disableAnimations;
    if (shouldPulse) {
      if (_pulseController == null) {
        _pulseController = AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2400),
        )..repeat();
      } else if (!_pulseController!.isAnimating) {
        _pulseController!.repeat();
      }
    } else {
      _disposePulseController();
    }
  }

  void _disposePulseController() {
    final ctrl = _pulseController;
    if (ctrl == null) return;
    _pulseController = null;
    ctrl.stop();
    ctrl.dispose();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _disposePulseController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final alertCount = widget.controller.aiAlertCount;

    return Semantics(
      button: true,
      label: 'Asisten AI',
      value: AiBadgeTier.semanticsValue(alertCount),
      excludeSemantics: true,
      child: SizedBox(
        width: 54,
        height: 54,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (_pulseController != null)
              AnimatedBuilder(
                animation: _pulseController!,
                builder: (context, child) {
                  final t = Curves.easeOut.transform(_pulseController!.value);
                  final scale = 1.0 + 0.35 * t;
                  final opacity = (1.0 - t).clamp(0.0, 1.0);
                  return IgnorePointer(
                    child: Transform.scale(
                      scale: scale,
                      child: Opacity(opacity: opacity, child: child),
                    ),
                  );
                },
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.orbHalo,
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [palette.orbGradientStart, palette.orbGradientEnd],
                ),
                border: Border.all(color: palette.orbRing, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: palette.orbShadow,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(-0.45, -0.45),
                            radius: 0.85,
                            colors: [
                              palette.headerOn.withValues(alpha: 0.18),
                              palette.headerOn.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _openAiSheet(context),
                        child: const Center(child: FrostBotMark()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -2,
              right: -2,
              child: IgnorePointer(child: _AiAlertBadge(count: alertCount)),
            ),
          ],
        ),
      ),
    );
  }

  void _openAiSheet(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark
          ? palette.surfaceContainer
          : palette.inverseSurface,
      showDragHandle: true,
      builder: (ctx) {
        final sheetPalette = ctx.palette;
        final sheetOn = isDark
            ? sheetPalette.onSurface
            : sheetPalette.onInverseSurface;
        final cardBg = isDark
            ? sheetPalette.surfaceHigh
            : Colors.white.withValues(alpha: 0.08);
        final btnFg = isDark ? sheetPalette.onPrimary : sheetPalette.primary;
        final warningColor = isDark
            ? sheetPalette.warning
            : sheetPalette.warningContainer;
        final errorColor = isDark
            ? sheetPalette.error
            : sheetPalette.errorContainer;
        final successColor = isDark
            ? sheetPalette.success
            : sheetPalette.successContainer;

        final items = <_AiInsight>[];
        if (widget.controller.pendingApprovals.isNotEmpty) {
          items.add(
            _AiInsight(
              icon: Icons.verified_outlined,
              color: sheetPalette.accent,
              title:
                  'Bukti Transfer (${widget.controller.pendingApprovals.length})',
              subtitle:
                  'Ada pembayaran menunggu persetujuan penjual sebelum stok dipotong.',
              actionLabel: 'Cek Order',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(3);
              },
            ),
          );
        }
        if (widget.controller.isOverOrder) {
          items.add(
            _AiInsight(
              icon: Icons.bolt,
              color: warningColor,
              title:
                  'Over Orderan (${widget.controller.toPackCount}/${widget.controller.settings.dailyOrderLimit})',
              subtitle:
                  'Antrean WA sedang padat. Pertimbangkan jeda jadwal kirim.',
              actionLabel: 'Lihat Order',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(3);
              },
            ),
          );
        }
        if (widget.controller.attentionProducts.isNotEmpty) {
          final sample = widget.controller.attentionProducts
              .take(2)
              .map((p) => '${p.nama} (${p.readyStock} ${p.satuan})')
              .join(' • ');
          items.add(
            _AiInsight(
              icon: Icons.inventory_2_outlined,
              color: errorColor,
              title: 'Stok Menipis & Habis',
              subtitle: sample,
              actionLabel: 'Restock',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(4);
              },
            ),
          );
        }
        if (widget.controller.overstockProducts.isNotEmpty) {
          final top = widget.controller.overstockProducts.first;
          items.add(
            _AiInsight(
              icon: Icons.trending_up,
              color: successColor,
              title: 'Stok Berlebih (${top.readyStock} ${top.satuan})',
              subtitle: '${top.nama} cocok dibuat promo bundling di WA.',
              actionLabel: 'Buka Stok',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(1);
              },
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              0,
              AppSpacing.pageMargin,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Arahan Agent AI',
                  style: AppText.headlineMd(ctx, color: sheetOn),
                ),
                const SizedBox(height: 4),
                Text(
                  items.isEmpty
                      ? 'Semua kondisi stok dan antrean terpantau aman.'
                      : '${items.length} kondisi aktif perlu perhatian penjual',
                  style: AppText.bodyMd(
                    ctx,
                    color: sheetOn.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final item in items) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, color: item.color, size: 22),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: AppText.labelLg(ctx, color: sheetOn),
                              ),
                              Text(
                                item.subtitle,
                                style: AppText.bodyMd(
                                  ctx,
                                  color: sheetOn.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: sheetPalette.accent,
                            foregroundColor: btnFg,
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: item.onAction,
                          child: Text(item.actionLabel),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AiAlertBadge extends StatefulWidget {
  const _AiAlertBadge({required this.count});

  final int count;

  @override
  State<_AiAlertBadge> createState() => _AiAlertBadgeState();
}

class _AiAlertBadgeState extends State<_AiAlertBadge>
    with TickerProviderStateMixin {
  static const Duration _tierTransitionDuration = Duration(milliseconds: 400);
  static const Duration _visibilityDuration = Duration(milliseconds: 240);
  static const Duration _countSwitchDuration = Duration(milliseconds: 180);

  AnimationController? _blinkController;
  AnimationController? _tierColorController;
  AiBadgeTier _lastVisibleTier = AiBadgeTier.neutral;
  int _lastVisibleCount = 0;

  Color? _fromBase;
  Color? _fromHighlight;
  Color? _fromFg;
  Color? _currentBase;
  Color? _currentHighlight;
  Color? _currentFg;
  bool _paletteInitialized = false;

  AiBadgeTier get _activeTier => AiBadgeTier.forCount(widget.count);
  bool get _isVisible => widget.count > 0;

  @override
  void initState() {
    super.initState();
    if (widget.count > 0) {
      _lastVisibleCount = widget.count;
      _lastVisibleTier = _activeTier;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final palette = context.palette;
    final colors = _colorsForTier(palette, _lastVisibleTier);
    if (!_paletteInitialized) {
      _paletteInitialized = true;
      _fromBase = colors.$1;
      _fromHighlight = colors.$2;
      _fromFg = colors.$3;
      _currentBase = colors.$1;
      _currentHighlight = colors.$2;
      _currentFg = colors.$3;
    } else if (_tierColorController == null ||
        !_tierColorController!.isAnimating) {
      _fromBase = colors.$1;
      _fromHighlight = colors.$2;
      _fromFg = colors.$3;
      _currentBase = colors.$1;
      _currentHighlight = colors.$2;
      _currentFg = colors.$3;
    }
    _syncBlinkController();
  }

  @override
  void didUpdateWidget(covariant _AiAlertBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prevTier = _lastVisibleTier;
    if (widget.count > 0) {
      _lastVisibleCount = widget.count;
      _lastVisibleTier = _activeTier;
      if (oldWidget.count <= 0) {
        // Saat baru muncul dari kondisi tersembunyi, langsung pakai warna tier target.
        final target = _colorsForTier(context.palette, _lastVisibleTier);
        _tierColorController?.stop();
        _fromBase = target.$1;
        _fromHighlight = target.$2;
        _fromFg = target.$3;
        _currentBase = target.$1;
        _currentHighlight = target.$2;
        _currentFg = target.$3;
      } else if (_lastVisibleTier != prevTier) {
        _startTierColorTransition(_lastVisibleTier);
      }
    }
    _syncBlinkController();
  }

  (Color base, Color highlight, Color fg) _colorsForTier(
    AppPalette palette,
    AiBadgeTier tier,
  ) {
    return switch (tier) {
      AiBadgeTier.yellow => (
        palette.aiBadgeYellowBg,
        palette.aiBadgeYellowHighlight,
        palette.aiBadgeYellowFg,
      ),
      AiBadgeTier.red => (
        palette.aiBadgeRedBg,
        palette.aiBadgeRedHighlight,
        palette.aiBadgeRedFg,
      ),
      AiBadgeTier.none || AiBadgeTier.neutral => (
        palette.aiBadgeNeutralBg,
        palette.aiBadgeNeutralHighlight,
        palette.aiBadgeNeutralFg,
      ),
    };
  }

  void _startTierColorTransition(AiBadgeTier targetTier) {
    final palette = context.palette;
    final target = _colorsForTier(palette, targetTier);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _tierColorController?.stop();
      _fromBase = target.$1;
      _fromHighlight = target.$2;
      _fromFg = target.$3;
      _currentBase = target.$1;
      _currentHighlight = target.$2;
      _currentFg = target.$3;
      return;
    }

    _fromBase = _currentBase ?? target.$1;
    _fromHighlight = _currentHighlight ?? target.$2;
    _fromFg = _currentFg ?? target.$3;
    final ctrl = _tierColorController ??= AnimationController(
      vsync: this,
      duration: _tierTransitionDuration,
    )..addListener(_onTierColorTick);
    ctrl.forward(from: 0.0);
  }

  void _onTierColorTick() {
    final ctrl = _tierColorController;
    if (ctrl == null || !mounted) return;
    final target = _colorsForTier(context.palette, _lastVisibleTier);
    final t = Curves.easeOutCubic.transform(ctrl.value);
    _currentBase = Color.lerp(_fromBase ?? target.$1, target.$1, t)!;
    _currentHighlight = Color.lerp(
      _fromHighlight ?? target.$2,
      target.$2,
      t,
    )!;
    _currentFg = Color.lerp(_fromFg ?? target.$3, target.$3, t)!;
  }

  void _onBlinkStatus(AnimationStatus status) {
    final ctrl = _blinkController;
    if (ctrl == null || !mounted || !_isVisible) return;
    if (status == AnimationStatus.completed) {
      ctrl.reverse();
    } else if (status == AnimationStatus.dismissed) {
      ctrl.forward();
    }
  }

  void _syncBlinkController() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final targetHalf = _lastVisibleTier.halfCycleDuration;
    final shouldBlink = _isVisible && !disableAnimations && targetHalf != null;

    if (!shouldBlink) {
      _disposeBlinkController();
      return;
    }

    final existing = _blinkController;
    if (existing == null) {
      _blinkController = AnimationController(vsync: this, duration: targetHalf)
        ..addStatusListener(_onBlinkStatus)
        ..forward();
    } else if (existing.duration != targetHalf) {
      // Ubah durasi siklus tanpa melompatkan posisi animasi saat ini.
      final currentValue = existing.value;
      final isForward = existing.status != AnimationStatus.reverse;
      existing.duration = targetHalf;
      if (isForward) {
        existing.forward(from: currentValue);
      } else {
        existing.reverse(from: currentValue);
      }
    } else if (!existing.isAnimating) {
      if (existing.value >= 1.0) {
        existing.reverse();
      } else {
        existing.forward();
      }
    }
  }

  void _disposeBlinkController() {
    final ctrl = _blinkController;
    if (ctrl == null) return;
    _blinkController = null;
    ctrl.removeStatusListener(_onBlinkStatus);
    ctrl.stop();
    ctrl.dispose();
  }

  @override
  void dispose() {
    _disposeBlinkController();
    final colorCtrl = _tierColorController;
    if (colorCtrl != null) {
      colorCtrl.removeListener(_onTierColorTick);
      colorCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final borderColor = isDark ? palette.surface : palette.headerOn;

    final displayCount = widget.count > 0 ? widget.count : _lastVisibleCount;
    final displayText = AiBadgeTier.formatCount(displayCount);
    if (displayCount <= 0 && !_isVisible) {
      return const SizedBox.shrink();
    }

    final fallbackColors = _colorsForTier(palette, _lastVisibleTier);
    final visDuration = disableAnimations ? Duration.zero : _visibilityDuration;
    final switchDuration = disableAnimations
        ? Duration.zero
        : _countSwitchDuration;

    final listenables = <Listenable>[
      if (_blinkController != null) _blinkController!,
      if (_tierColorController != null) _tierColorController!,
    ];

    Widget buildBackground() {
      if (listenables.isEmpty) {
        final base = _currentBase ?? fallbackColors.$1;
        final hi = _currentHighlight ?? fallbackColors.$2;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: hi.withValues(alpha: 0.24),
                blurRadius: 4,
              ),
            ],
          ),
        );
      }

      return AnimatedBuilder(
        animation: Listenable.merge(listenables),
        builder: (context, _) {
          final rawBlink = _blinkController?.value ?? 0.0;
          final blinkT = disableAnimations
              ? 0.0
              : Curves.easeInOutSine.transform(rawBlink);
          final base = _currentBase ?? fallbackColors.$1;
          final hi = _currentHighlight ?? fallbackColors.$2;
          final bg = Color.lerp(base, hi, blinkT)!;
          final shadowAlpha = 0.14 + 0.34 * blinkT;
          final blur = 3.0 + 7.0 * blinkT;
          final spread = 1.2 * blinkT;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: hi.withValues(alpha: shadowAlpha),
                  blurRadius: blur,
                  spreadRadius: spread,
                ),
              ],
            ),
          );
        },
      );
    }

    Widget buildForegroundText() {
      final fg = _currentFg ?? fallbackColors.$3;
      final switcher = AnimatedSwitcher(
        duration: switchDuration,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
            child: child,
          ),
        ),
        child: Text(
          displayText,
          key: ValueKey(displayText),
          style: AppText.monoMd(
            context,
            color: fg,
            size: 11,
            weight: FontWeight.w700,
          ),
        ),
      );
      return switcher;
    }

    return RepaintBoundary(
      child: AnimatedScale(
        scale: _isVisible ? 1.0 : 0.0,
        duration: visDuration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _isVisible ? 1.0 : 0.0,
          duration: visDuration,
          curve: Curves.easeOutCubic,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(child: buildBackground()),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  child: _tierColorController == null
                      ? buildForegroundText()
                      : AnimatedBuilder(
                          animation: _tierColorController!,
                          builder: (_, __) => buildForegroundText(),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AiInsight {
  const _AiInsight({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;
}
