import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';

/// Logo aplikasi yang dapat diketuk untuk membuka info "Tentang Dapur Beku".
class FrostLogoButton extends StatelessWidget {
  const FrostLogoButton({
    super.key,
    this.size = 40,
    this.iconSize = 22,
    this.borderRadius = AppRadius.md,
    this.borderColor,
  });

  final double size;
  final double iconSize;
  final double borderRadius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    return Semantics(
      button: true,
      label: AppInfo.semanticsLabel,
      child: Material(
        color: palette.headerControlBg,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: borderColor != null
              ? BorderSide(color: borderColor!)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: () => showAboutDapurBekuSheet(context),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              AppInfo.logoAssetPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAboutDapurBekuSheet(BuildContext context) {
  final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(maxWidth: 640, maxHeight: maxHeight),
    builder: (ctx) => const _AboutDapurBekuSheet(),
  );
}

class _AboutDapurBekuSheet extends StatefulWidget {
  const _AboutDapurBekuSheet();

  @override
  State<_AboutDapurBekuSheet> createState() => _AboutDapurBekuSheetState();
}

class _AboutDapurBekuSheetState extends State<_AboutDapurBekuSheet>
    with SingleTickerProviderStateMixin {
  static const _introDurationMs = 500;
  static const _heroEndMs = 300;
  static const _cardStaggerMs = 60;
  static const _cardDurationMs = 320;

  late final Future<PackageInfo> _packageInfoFuture =
      PackageInfo.fromPlatform();
  late final AnimationController _introController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _introDurationMs),
  );
  bool _introStarted = false;

  late final Animation<double> _heroProgress = CurvedAnimation(
    parent: _introController,
    curve: const Interval(
      0.0,
      _heroEndMs / _introDurationMs,
      curve: Curves.easeOutCubic,
    ),
  );

  static const _featureIcons = [
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.calendar_today_outlined,
    Icons.smart_toy_outlined,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _introStarted = true;
      _introController.value = 1.0;
    } else if (!_introStarted) {
      _introStarted = true;
      _introController.forward();
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  (Color fg, Color bg) _featureColors(AppPalette palette, int index) {
    return switch (index) {
      0 => (palette.secondary, palette.secondaryContainer),
      1 => (palette.success, palette.successContainer),
      2 => (palette.warning, palette.warningContainer),
      _ => (palette.primary, palette.surfaceContainer),
    };
  }

  Animation<double> _cardProgress(int index) {
    final startMs = (index * _cardStaggerMs).clamp(0, _introDurationMs);
    final endMs = (startMs + _cardDurationMs).clamp(startMs, _introDurationMs);
    return CurvedAnimation(
      parent: _introController,
      curve: Interval(
        startMs / _introDurationMs,
        endMs / _introDurationMs,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom + AppSpacing.xl;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 340 || textScale > 1.3;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            bottomPad,
          ),
          child: FutureBuilder<PackageInfo>(
            future: _packageInfoFuture,
            builder: (context, snapshot) {
              final info = snapshot.data;
              final versionText = info != null
                  ? (info.buildNumber.isNotEmpty
                        ? 'Versi ${info.version} · Build ${info.buildNumber}'
                        : 'Versi ${info.version}')
                  : (snapshot.hasError
                        ? AppInfo.versionUnavailable
                        : AppInfo.versionLoading);

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(AppInfo.sheetTitle, style: AppText.headlineMd(context)),
                  const SizedBox(height: AppSpacing.md),
                  _EntranceSlideFade(
                    progress: _heroProgress,
                    offsetY: 12,
                    disableAnimations: disableAnimations,
                    child: _AboutHeroCard(versionText: versionText),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (
                    var i = 0;
                    i < AppInfo.descriptionParagraphs.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppInfo.descriptionParagraphs[i],
                      style: AppText.bodyMd(context),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(AppInfo.featuresTitle, style: AppText.titleMd(context)),
                  const SizedBox(height: AppSpacing.md),
                  _buildFeaturesGrid(
                    context,
                    palette: palette,
                    singleColumn: singleColumn,
                    disableAnimations: disableAnimations,
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFeaturesGrid(
    BuildContext context, {
    required AppPalette palette,
    required bool singleColumn,
    required bool disableAnimations,
  }) {
    final cards = <Widget>[
      for (var i = 0; i < AppInfo.features.length; i++)
        Builder(
          builder: (context) {
            final feature = AppInfo.features[i];
            final (iconColor, tileBg) = _featureColors(palette, i);
            return _EntranceSlideFade(
              progress: _cardProgress(i),
              offsetY: 16,
              disableAnimations: disableAnimations,
              child: _FeatureCard(
                icon: _featureIcons[i % _featureIcons.length],
                iconColor: iconColor,
                tileBackground: tileBg,
                title: feature.title,
                subtitle: feature.subtitle,
              ),
            );
          },
        ),
    ];

    if (singleColumn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            cards[i],
          ],
        ],
      );
    }

    return Column(
      children: [
        for (var rowStart = 0; rowStart < cards.length; rowStart += 2) ...[
          if (rowStart > 0) const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cards[rowStart]),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: rowStart + 1 < cards.length
                      ? cards[rowStart + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AboutHeroCard extends StatelessWidget {
  const _AboutHeroCard({required this.versionText});

  final String versionText;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.loginHeaderStart, palette.loginHeaderEnd],
        ),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: palette.headerOn.withValues(alpha: 0.18),
                  ),
                ),
              ),
              Container(
                width: 64,
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: palette.headerControlBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: palette.headerOn.withValues(alpha: 0.12),
                  ),
                ),
                child: Image.asset(
                  AppInfo.logoAssetPath,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppInfo.appName,
            style: AppText.headlineMd(context, color: palette.headerOn),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppInfo.tagline,
            style: AppText.bodyMd(context, color: palette.headerOnMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: palette.headerOn.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              versionText,
              style: AppText.monoMd(context, color: palette.headerOn),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.iconColor,
    required this.tileBackground,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color tileBackground;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tileBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppText.labelLg(context)),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: AppText.bodyMd(context)),
        ],
      ),
    );
  }
}

class _EntranceSlideFade extends StatelessWidget {
  const _EntranceSlideFade({
    required this.progress,
    required this.offsetY,
    required this.disableAnimations,
    required this.child,
  });

  final Animation<double> progress;
  final double offsetY;
  final bool disableAnimations;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (disableAnimations) return child;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final t = progress.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1.0 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
