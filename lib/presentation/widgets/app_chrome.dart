import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import 'about_sheet.dart';
import 'notification_center_sheet.dart';

/// Header Frost-Navy atas yang konsisten di semua 5 tab utama (parity Stitch).
class FrostHeader extends StatelessWidget {
  const FrostHeader({
    super.key,
    required this.storeName,
    this.bottomChild,
  });

  final String storeName;
  final Widget? bottomChild;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colorScheme = Theme.of(context).colorScheme;
    final topPad = MediaQuery.paddingOf(context).top;
    final scope = NotificationScope.maybeOf(context);
    final notifController = scope?.notifier;
    final unreadCount = notifController?.unreadCount ?? 0;
    final badgeText = notifController?.unreadBadgeLabel ?? '';
    final storeLabel = storeLabelFor(storeName);
    final dateLabel = formatLongDate(DateTime.now());
    final headerSemantics = headerSemanticsLabel(
      storeLabel: storeLabel,
      dateLabel: dateLabel,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: palette.headerBg,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(AppRadius.xl),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          topPad + AppSpacing.lg,
          AppSpacing.pageMargin,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const FrostLogoButton(
                  size: 40,
                  iconSize: 22,
                  borderRadius: AppRadius.md,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Semantics(
                    container: true,
                    label: headerSemantics,
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppInfo.appName,
                            style: AppText.headlineMd(
                              context,
                              color: palette.headerOn,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (storeLabel != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.storefront_outlined,
                                  size: 14,
                                  color: palette.headerOn.withValues(
                                    alpha: 0.9,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    storeLabel,
                                    style: AppText.labelLg(
                                      context,
                                      color: palette.headerOn.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          Text(
                            dateLabel,
                            style: AppText.labelMd(
                              context,
                              color: palette.headerOnMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  button: true,
                  label: 'Buka notifikasi',
                  child: Material(
                    color: palette.headerControlBg,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: notifController == null
                          ? null
                          : () => showNotificationCenterSheet(
                              context,
                              controller: notifController,
                              onNavigateTab: scope!.onNavigateTab,
                            ),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.notifications_outlined,
                              color: palette.headerOn,
                              size: 22,
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.error,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: palette.headerControlBg,
                                      width: 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    badgeText,
                                    style: AppText.monoMd(
                                      context,
                                      color: colorScheme.onError,
                                      size: 10,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (bottomChild != null) ...[
              const SizedBox(height: AppSpacing.lg),
              bottomChild!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Bottom navigation bar melayang 5-tab (Beranda, Stok, Settings, Order, Jadwal)
/// dengan efek glass & indikator pill bergeser seperti desain Stitch.
class FloatingGlassNav extends StatelessWidget {
  const FloatingGlassNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const _items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
    (
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
      label: 'Stok',
    ),
    (
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      label: 'Settings',
    ),
    (
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: 'Order',
    ),
    (
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today,
      label: 'Jadwal',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomPad + 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.surfaceLowest.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: palette.outlineVariant.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.navShadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slotWidth = constraints.maxWidth / _items.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      left: currentIndex * slotWidth,
                      top: 0,
                      bottom: 0,
                      width: slotWidth,
                      child: Container(
                        decoration: BoxDecoration(
                          color: palette.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(_items.length, (i) {
                        final item = _items[i];
                        final active = i == currentIndex;
                        final color = active
                            ? palette.onSecondaryContainer
                            : palette.onSurfaceVariant;
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => onSelect(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    active ? item.activeIcon : item.icon,
                                    size: 21,
                                    color: color,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.label,
                                    style: AppText.labelSm(
                                      context,
                                      color: color,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

enum BadgeTone { error, warning, success, info }

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (bg, fg) = switch (tone) {
      BadgeTone.error => (palette.errorContainer, palette.onErrorContainer),
      BadgeTone.warning => (
        palette.warningContainer,
        palette.onWarningContainer,
      ),
      BadgeTone.success => (
        palette.successContainer,
        palette.onSuccessContainer,
      ),
      BadgeTone.info => (
        palette.secondaryContainer,
        palette.onSecondaryContainer,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 4),
          Text(label, style: AppText.labelMd(context, color: fg)),
        ],
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        children: [
          Icon(icon, size: 32, color: context.palette.outline),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppText.titleMd(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppText.bodyMd(context),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
