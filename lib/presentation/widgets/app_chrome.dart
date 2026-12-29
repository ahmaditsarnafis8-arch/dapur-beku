import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import 'about_sheet.dart';
import 'liquid_glass.dart';
import 'notification_center_sheet.dart';

export 'floating_glass_nav.dart';

/// Header Frost-Navy atas yang konsisten di semua 5 tab utama (parity Stitch).
class FrostHeader extends StatefulWidget {
  const FrostHeader({
    super.key,
    required this.storeName,
    this.bottomChild,
  });

  final String storeName;
  final Widget? bottomChild;

  @override
  State<FrostHeader> createState() => _FrostHeaderState();
}

class _FrostHeaderState extends State<FrostHeader> {
  Timer? _clockTimer;
  final ValueNotifier<DateTime> _now = ValueNotifier(DateTime.now());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `IndexedStack` menyembunyikan tab lain lewat `Visibility`, jadi jam hanya
    // berdetak di tab yang sedang dibuka.
    if (Visibility.of(context)) {
      if (_clockTimer != null) return;
      _now.value = DateTime.now();
      _clockTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _now.value = DateTime.now(),
      );
    } else {
      _clockTimer?.cancel();
      _clockTimer = null;
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colorScheme = Theme.of(context).colorScheme;
    final topPad = MediaQuery.paddingOf(context).top;
    final scope = NotificationScope.maybeOf(context);
    final notifController = scope?.notifier;
    final unreadCount = notifController?.unreadCount ?? 0;
    final badgeText = notifController?.unreadBadgeLabel ?? '';
    final storeLabel = storeLabelFor(widget.storeName);
    final dateStyle = GoogleFonts.outfit(
      fontSize: 13,
      height: 1.2,
      letterSpacing: 0.15,
      fontWeight: FontWeight.w500,
      color: palette.headerOnMuted,
    );
    final clockStyle = GoogleFonts.jetBrainsMono(
      fontSize: 15,
      height: 1.2,
      letterSpacing: 0.4,
      fontWeight: FontWeight.w600,
      color: palette.headerOn.withValues(alpha: 0.96),
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: LiquidGlass(
        tone: LiquidGlassTone.storm,
        blur: 0,
        frost: 0.45,
        sheenAlpha: 0.18,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(30),
          bottom: Radius.circular(AppRadius.xl + 4),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          topPad + AppSpacing.md + 2,
          AppSpacing.pageMargin,
          widget.bottomChild != null ? AppSpacing.lg : AppSpacing.md + 4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const FrostLogoButton(
                  size: 48,
                  iconSize: 24,
                  borderRadius: AppRadius.md,
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: ValueListenableBuilder<DateTime>(
                    valueListenable: _now,
                    builder: (context, now, child) => Semantics(
                      container: true,
                      label: headerSemanticsLabel(
                        storeLabel: storeLabel,
                        dateLabel:
                            '${formatHeaderDate(now)}, ${formatRealtimeClock(now)}',
                      ),
                      child: child,
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        AppInfo.appName,
                        style: AppText.headlineMd(
                          context,
                          color: palette.headerOn,
                        ).copyWith(
                          fontSize: 21,
                          height: 1.15,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                        width: 40,
                        height: 40,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.notifications_outlined,
                              color: palette.headerOn,
                              size: 20,
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                top: 3,
                                right: 3,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 17,
                                    minHeight: 17,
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
                                      size: 9.5,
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
            const SizedBox(height: AppSpacing.md),
            ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: storeLabel != null
                        ? Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.storefront_outlined,
                                  size: 26,
                                  color: palette.headerOn.withValues(
                                    alpha: 0.92,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    storeLabel,
                                    style: AppText.labelLg(
                                      context,
                                      color: palette.headerOn.withValues(
                                        alpha: 0.92,
                                      ),
                                    ).copyWith(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.15,
                                      height: 1.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  RepaintBoundary(
                    child: ValueListenableBuilder<DateTime>(
                      valueListenable: _now,
                      builder: (context, now, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatHeaderDate(now),
                            style: dateStyle,
                            maxLines: 1,
                            softWrap: false,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            formatRealtimeClock(now),
                            style: clockStyle,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.bottomChild != null) ...[
              const SizedBox(height: AppSpacing.md),
              widget.bottomChild!,
            ],
          ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (dotColor, textColor) = switch (tone) {
      BadgeTone.error => (
        palette.error,
        isDark ? palette.error : palette.onErrorContainer,
      ),
      BadgeTone.warning => (
        palette.warning,
        isDark ? palette.warning : palette.onWarningContainer,
      ),
      BadgeTone.success => (
        palette.success,
        isDark ? palette.success : palette.onSuccessContainer,
      ),
      BadgeTone.info => (
        const Color(0xFF1D9BF0),
        isDark ? palette.onSurface : const Color(0xFF0B5CAB),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.9),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14183A66),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
              boxShadow: [
                BoxShadow(
                  color: dotColor.withValues(alpha: 0.65),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.labelMd(context, color: textColor).copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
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
    return LiquidGlass(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      blur: 0,
      frost: 0.3,
      sheenAlpha: 0.1,
      fillOpacity: 0.82,
      padding: padding,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: child,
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
