import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import 'app_chrome.dart';

/// Logo salju yang dapat diketuk untuk membuka info "Tentang Dapur Beku".
class FrostLogoButton extends StatelessWidget {
  const FrostLogoButton({
    super.key,
    this.size = 40,
    this.iconSize = 22,
    this.borderRadius = AppRadius.md,
  });

  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppInfo.semanticsLabel,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: () => showAboutDapurBekuSheet(context),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              Icons.ac_unit,
              color: AppColors.onPrimary,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAboutDapurBekuSheet(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _AboutDapurBekuSheet(parentMessenger: messenger),
  );
}

class _AboutDapurBekuSheet extends StatefulWidget {
  const _AboutDapurBekuSheet({this.parentMessenger});

  final ScaffoldMessengerState? parentMessenger;

  @override
  State<_AboutDapurBekuSheet> createState() => _AboutDapurBekuSheetState();
}

class _AboutDapurBekuSheetState extends State<_AboutDapurBekuSheet> {
  late final Future<PackageInfo> _packageInfoFuture =
      PackageInfo.fromPlatform();

  static const _featureIcons = [
    Icons.inventory_2_outlined,
    Icons.receipt_long_outlined,
    Icons.calendar_today_outlined,
    Icons.smart_toy_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          AppSpacing.xl,
        ),
        child: FutureBuilder<PackageInfo>(
          future: _packageInfoFuture,
          builder: (context, snapshot) {
            final info = snapshot.data;
            final versionText = info != null
                ? 'Versi ${info.version} (Build ${info.buildNumber})'
                : (snapshot.hasError
                      ? AppInfo.versionUnavailable
                      : AppInfo.versionLoading);

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppInfo.sheetTitle, style: AppText.headlineMd()),
                const SizedBox(height: AppSpacing.lg),
                SurfaceCard(
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          Icons.ac_unit,
                          color: AppColors.onPrimary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppInfo.appName, style: AppText.titleMd()),
                            const SizedBox(height: 2),
                            Text(versionText, style: AppText.monoMd()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(AppInfo.description, style: AppText.bodyMd()),
                const SizedBox(height: AppSpacing.lg),
                Text(AppInfo.featuresTitle, style: AppText.titleMd()),
                const SizedBox(height: AppSpacing.sm),
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < AppInfo.features.length; i++) ...[
                        if (i > 0) const Divider(),
                        ListTile(
                          leading: Icon(
                            _featureIcons[i % _featureIcons.length],
                            color: AppColors.secondary,
                          ),
                          title: Text(
                            AppInfo.features[i].title,
                            style: AppText.labelLg(),
                          ),
                          subtitle: Text(
                            AppInfo.features[i].subtitle,
                            style: AppText.bodyMd(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(AppInfo.developerSectionTitle, style: AppText.titleMd()),
                const SizedBox(height: AppSpacing.sm),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppInfo.developerName, style: AppText.labelLg()),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppInfo.supportContact,
                              style: AppText.bodyMd(),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                const ClipboardData(
                                  text: AppInfo.supportContact,
                                ),
                              );
                              widget.parentMessenger?.showSnackBar(
                                const SnackBar(
                                  content: Text(AppInfo.copyContactSuccess),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text(AppInfo.copyContactLabel),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(AppInfo.copyrightYear, style: AppText.labelMd()),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () {
                    showLicensePage(
                      context: context,
                      applicationName: AppInfo.appName,
                      applicationVersion: info != null
                          ? '${info.version}+${info.buildNumber}'
                          : null,
                      applicationLegalese:
                          '${AppInfo.copyrightYear} ${AppInfo.developerName}',
                      applicationIcon: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: const Icon(
                          Icons.ac_unit,
                          color: AppColors.onPrimary,
                          size: 30,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text(AppInfo.licenseButtonLabel),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
