import 'package:flutter/material.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/product.dart';
import '../../state/app_controller.dart';
import 'ai_badge_tier.dart';
import 'centered_dialog.dart';
import 'liquid_glass.dart';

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

/// Denyut halo di belakang orb: hanya lapisan ini yang digambar ulang tiap
/// frame, tanpa membangun ulang widget lain.
class _PulsePainter extends CustomPainter {
  _PulsePainter({required this.animation, required this.color})
    : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOut.transform(animation.value);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 * (1.0 + 0.35 * t),
      Paint()..color = color.withValues(alpha: color.a * (1.0 - t)),
    );
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.color != color;
}

/// Tombol AssistiveTouch Agent AI melayang + dialog tengah "Arahan Agent AI".
class AiAssistiveButton extends StatefulWidget {
  const AiAssistiveButton({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    this.onNavigateRestock,
    this.onNavigateJadwalKirim,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback? onNavigateRestock;
  final VoidCallback? onNavigateJadwalKirim;

  @override
  State<AiAssistiveButton> createState() => _AiAssistiveButtonState();
}

class _AiAssistiveButtonState extends State<AiAssistiveButton>
    with TickerProviderStateMixin {
  AnimationController? _pulseController;
  bool _isPressed = false;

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

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: 'Asisten AI',
      value: AiBadgeTier.semanticsValue(alertCount),
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: 54,
          height: 54,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (_pulseController != null)
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: const Size.square(54),
                      painter: _PulsePainter(
                        animation: _pulseController!,
                        color: palette.orbHalo,
                      ),
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.headerBg, palette.headerControlBg],
                  ),
                  border: Border.all(
                    color: palette.headerOn.withValues(alpha: 0.42),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.accent.withValues(alpha: 0.42),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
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
                          onHighlightChanged: (highlighted) {
                            if (_isPressed != highlighted) {
                              setState(() => _isPressed = highlighted);
                            }
                          },
                          onTap: () => _openAiDialog(context),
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
      ),
    );
  }

  void _openAiDialog(BuildContext context) {
    showCenteredScaleDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final palette = ctx.palette;
        final titleColor = palette.onSurface;
        final mutedColor = palette.onSurfaceVariant;
        final screenHeight = MediaQuery.sizeOf(ctx).height;

        final sections = <_AiSection>[];

        if (widget.controller.pendingApprovals.isNotEmpty) {
          final pending = widget.controller.pendingApprovals;
          sections.add(
            _AiSection(
              key: 'approvals',
              icon: Icons.verified_outlined,
              color: palette.accent,
              badgeBg: palette.secondaryContainer,
              title: 'Transfer',
              count: pending.length,
              items: [
                for (final approval in pending)
                  () {
                    final order = widget.controller.orderById(
                      approval.orderId,
                    );
                    return _AiInsightItem(
                      title: order?.orderCode ?? 'Pesanan',
                      subtitle:
                          '${order?.customerName ?? 'Pembeli'} menunggu verifikasi.',
                    );
                  }(),
              ],
              actionLabel: 'Cek',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(3);
              },
            ),
          );
        }

        if (widget.controller.attentionProducts.isNotEmpty) {
          final attention = widget.controller.attentionProducts;
          sections.add(
            _AiSection(
              key: 'stock',
              icon: Icons.inventory_2_outlined,
              color: palette.warning,
              badgeBg: palette.warningContainer,
              title: 'Stok',
              count: attention.length,
              items: [
                for (final p in attention)
                  _AiInsightItem(
                    title: p.status == StockStatus.habis
                        ? 'Habis • ${p.nama}'
                        : 'Menipis • ${p.nama}',
                    subtitle: p.status == StockStatus.habis
                        ? 'Sisa 0 ${p.satuan} (min. ${p.minStock} ${p.satuan})'
                        : 'Sisa ${p.readyStock} ${p.satuan} (min. ${p.minStock} ${p.satuan})',
                    isCritical: p.status == StockStatus.habis,
                  ),
              ],
              actionLabel: 'Isi Ulang',
              onAction: () {
                Navigator.pop(ctx);
                if (widget.onNavigateRestock != null) {
                  widget.onNavigateRestock!();
                } else {
                  widget.onNavigateTab(4);
                }
              },
            ),
          );
        }

        if (widget.controller.isOverOrder) {
          sections.add(
            _AiSection(
              key: 'over_order',
              icon: Icons.bolt_rounded,
              color: palette.warning,
              badgeBg: palette.warningContainer,
              title: 'Kelebihan Pesanan',
              count: widget.controller.toPackCount,
              items: [
                _AiInsightItem(
                  title:
                      '${widget.controller.toPackCount}/${AppController.maxOverOrderLimit} pesanan dikemas',
                  subtitle:
                      'Melebihi batas ${AppController.maxOverOrderLimit} pesanan. Pertimbangkan jeda kirim.',
                ),
              ],
              actionLabel: 'Lihat',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(3);
              },
            ),
          );
        }

        final conflicts = widget.controller.conflictingScheduleGroups;
        if (conflicts.isNotEmpty) {
          sections.add(
            _AiSection(
              key: 'conflicts',
              icon: Icons.event_busy_outlined,
              color: palette.error,
              badgeBg: palette.errorContainer,
              title: 'Jadwal',
              count: conflicts.length,
              items: [
                for (final group in conflicts)
                  _AiInsightItem(
                    title:
                        '${relativeDayLabel(group.date)} • ${group.timeLabel} (${group.orders.length} pesanan)',
                    subtitle: group.orders
                        .map((o) => '${o.customerName} (${o.orderCode})')
                        .join(' • '),
                    isCritical: true,
                  ),
              ],
              actionLabel: 'Lihat Jadwal',
              onAction: () {
                Navigator.pop(ctx);
                if (widget.onNavigateJadwalKirim != null) {
                  widget.onNavigateJadwalKirim!();
                } else {
                  widget.onNavigateTab(4);
                }
              },
            ),
          );
        }

        if (widget.controller.overstockProducts.isNotEmpty) {
          final overstock = widget.controller.overstockProducts;
          sections.add(
            _AiSection(
              key: 'overstock',
              icon: Icons.trending_up_rounded,
              color: palette.success,
              badgeBg: palette.successContainer,
              title: 'Berlebih',
              count: overstock.length,
              items: [
                for (final p in overstock)
                  _AiInsightItem(
                    title: p.nama,
                    subtitle: '${p.readyStock} ${p.satuan} tersedia.',
                  ),
              ],
              actionLabel: 'Lihat',
              onAction: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(1);
              },
            ),
          );
        }

        final totalCount = widget.controller.aiAlertCount;

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageMargin,
            vertical: 32,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: screenHeight * 0.74,
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x38183A66),
                    blurRadius: 48,
                    offset: Offset(0, 20),
                  ),
                ],
              ),
              child: LiquidGlass(
                borderRadius: BorderRadius.circular(30),
                blur: 24,
                frost: 0.74,
                sheenAlpha: 0.24,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: Image.asset(
                            AppInfo.aiLogoAssetPath,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Arahan Asisten AI',
                                style: AppText.titleMd(ctx, color: titleColor),
                              ),
                              if (sections.isNotEmpty)
                                Text(
                                  '$totalCount perlu perhatian',
                                  style: AppText.labelMd(ctx, color: mutedColor),
                                ),
                            ],
                          ),
                        ),
                        SnowstormPressable(
                          onTap: () => Navigator.pop(ctx),
                          borderRadius: BorderRadius.circular(999),
                          semanticsLabel: 'Tutup',
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              color: mutedColor,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (sections.isEmpty)
                      LiquidGlass(
                        borderRadius: BorderRadius.circular(20),
                        blur: 0,
                        frost: 0.42,
                        sheenAlpha: 0.14,
                        fillOpacity: 0.68,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xl,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: palette.success,
                              size: 32,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Tidak ada yang perlu dilakukan untuk saat ini.',
                              style: AppText.bodyMd(ctx, color: titleColor),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: _ExpandableSectionsList(sections: sections),
                      ),
                  ],
                ),
              ),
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

class _ExpandableSectionsList extends StatefulWidget {
  const _ExpandableSectionsList({required this.sections});

  final List<_AiSection> sections;

  @override
  State<_ExpandableSectionsList> createState() =>
      _ExpandableSectionsListState();
}

class _ExpandableSectionsListState extends State<_ExpandableSectionsList> {
  final ScrollController _scrollController = ScrollController();
  String? _expandedKey;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggle(String key) {
    setState(() {
      _expandedKey = _expandedKey == key ? null : key;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _scrollController,
      radius: const Radius.circular(999),
      child: ListView.separated(
        controller: _scrollController,
        shrinkWrap: true,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(right: 2),
        itemCount: widget.sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final section = widget.sections[index];
          return _AiSectionCard(
            section: section,
            expanded: _expandedKey == section.key,
            onToggle: () => _toggle(section.key),
          );
        },
      ),
    );
  }
}

class _AiSectionCard extends StatelessWidget {
  const _AiSectionCard({
    required this.section,
    required this.expanded,
    required this.onToggle,
  });

  final _AiSection section;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return LiquidGlass(
      borderRadius: BorderRadius.circular(20),
      blur: 0,
      frost: 0.42,
      sheenAlpha: 0.14,
      fillOpacity: isDark ? 0.62 : 0.72,
      borderColor: expanded
          ? section.color.withValues(alpha: 0.42)
          : Colors.white.withValues(alpha: isDark ? 0.22 : 0.76),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: section.badgeBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        section.icon,
                        color: section.color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        section.title,
                        style: AppText.labelLg(
                          context,
                          color: palette.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: section.badgeBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${section.count}',
                        style: AppText.monoMd(
                          context,
                          color: section.color,
                          size: 12,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: animDuration,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: palette.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          height: 1,
                          color: palette.outlineVariant.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (var i = 0; i < section.items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 6),
                          LiquidGlass(
                            borderRadius: BorderRadius.circular(14),
                            blur: 0,
                            frost: 0.3,
                            sheenAlpha: 0.08,
                            fillOpacity: isDark ? 0.5 : 0.72,
                            borderColor: section.items[i].isCritical
                                ? palette.error.withValues(alpha: 0.38)
                                : Colors.white.withValues(
                                    alpha: isDark ? 0.16 : 0.78,
                                  ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  section.items[i].title,
                                  style: AppText.labelMd(
                                    context,
                                    color: section.items[i].isCritical
                                        ? palette.error
                                        : palette.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  section.items[i].subtitle,
                                  style: AppText.bodyMd(
                                    context,
                                    color: palette.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        SnowstormPressable(
                          onTap: section.onAction,
                          variant: SnowstormVariant.chipSelected,
                          baseFill: [palette.primary, palette.primaryContainer],
                          baseBorder: Colors.white.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                          semanticsLabel: section.actionLabel,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: Text(
                                section.actionLabel,
                                style: AppText.labelLg(
                                  context,
                                  color: palette.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _AiSection {
  const _AiSection({
    required this.key,
    required this.icon,
    required this.color,
    required this.badgeBg,
    required this.title,
    required this.count,
    required this.items,
    required this.actionLabel,
    required this.onAction,
  });

  final String key;
  final IconData icon;
  final Color color;
  final Color badgeBg;
  final String title;
  final int count;
  final List<_AiInsightItem> items;
  final String actionLabel;
  final VoidCallback onAction;
}

class _AiInsightItem {
  const _AiInsightItem({
    required this.title,
    required this.subtitle,
    this.isCritical = false,
  });

  final String title;
  final String subtitle;
  final bool isCritical;
}
