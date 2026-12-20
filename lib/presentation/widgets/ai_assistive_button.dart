import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../state/app_controller.dart';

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
    final count = widget.controller.aiInsightCount;

    return Semantics(
      button: true,
      label: 'Asisten AI',
      value: '$count saran',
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
            if (count > 0)
              Positioned(
                top: -2,
                right: -2,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 22,
                      minHeight: 22,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: palette.headerControlBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.headerOn, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$count',
                      style: AppText.monoMd(
                        context,
                        color: palette.headerOn,
                        size: 11,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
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
