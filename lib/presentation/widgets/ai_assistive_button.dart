import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../state/app_controller.dart';

/// Tombol AssistiveTouch Agent AI melayang + sheet "Arahan Agent AI" (dari Stitch).
class AiAssistiveButton extends StatelessWidget {
  const AiAssistiveButton({
    super.key,
    required this.controller,
    required this.onNavigateTab,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final count = controller.aiInsightCount;
    return Material(
      color: palette.primary,
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: palette.orbShadow,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _openAiSheet(context),
        child: SizedBox(
          width: 54,
          height: 54,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(Icons.auto_awesome, color: palette.onPrimary, size: 24),
              if (count > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: palette.onSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.onPrimary, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$count',
                      style: AppText.monoMd(
                        context,
                        color: palette.onPrimary,
                        size: 11,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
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
        if (controller.pendingApprovals.isNotEmpty) {
          items.add(
            _AiInsight(
              icon: Icons.verified_outlined,
              color: sheetPalette.accent,
              title: 'Bukti Transfer (${controller.pendingApprovals.length})',
              subtitle:
                  'Ada pembayaran menunggu persetujuan penjual sebelum stok dipotong.',
              actionLabel: 'Cek Order',
              onAction: () {
                Navigator.pop(ctx);
                onNavigateTab(3);
              },
            ),
          );
        }
        if (controller.isOverOrder) {
          items.add(
            _AiInsight(
              icon: Icons.bolt,
              color: warningColor,
              title:
                  'Over Orderan (${controller.toPackCount}/${controller.settings.dailyOrderLimit})',
              subtitle:
                  'Antrean WA sedang padat. Pertimbangkan jeda jadwal kirim.',
              actionLabel: 'Lihat Order',
              onAction: () {
                Navigator.pop(ctx);
                onNavigateTab(3);
              },
            ),
          );
        }
        if (controller.attentionProducts.isNotEmpty) {
          final sample = controller.attentionProducts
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
                onNavigateTab(4);
              },
            ),
          );
        }
        if (controller.overstockProducts.isNotEmpty) {
          final top = controller.overstockProducts.first;
          items.add(
            _AiInsight(
              icon: Icons.trending_up,
              color: successColor,
              title: 'Stok Berlebih (${top.readyStock} ${top.satuan})',
              subtitle: '${top.nama} cocok dibuat promo bundling di WA.',
              actionLabel: 'Buka Stok',
              onAction: () {
                Navigator.pop(ctx);
                onNavigateTab(1);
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
