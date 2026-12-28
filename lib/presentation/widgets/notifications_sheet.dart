import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_controller.dart';
import 'app_chrome.dart';

void showNotificationsSheet(
  BuildContext context,
  AppController controller,
  ValueChanged<int> onNavigateTab,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final palette = ctx.palette;
      final approvals = controller.pendingApprovals;
      final recentOrders = controller.activeOrders.take(5).toList();
      final attention = controller.attentionProducts;

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.58,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (ctx, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            AppSpacing.xl,
          ),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pusat Notifikasi', style: AppText.headlineMd(ctx)),
                TextButton(
                  onPressed: () {
                    controller.refresh();
                  },
                  child: const Text('Segarkan'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            if (approvals.isEmpty && recentOrders.isEmpty && attention.isEmpty)
              const EmptyStateCard(
                icon: Icons.notifications_none,
                title: 'Belum ada notifikasi',
                subtitle:
                    'Info pesanan masuk, bukti transfer, dan stok menipis akan tampil di sini.',
              ),

            if (approvals.isNotEmpty) ...[
              Text(
                'Konfirmasi Pembayaran (${approvals.length})',
                style: AppText.labelLg(ctx, color: palette.primary),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final a in approvals) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 4,
                  ),
                  tileColor: a.isMatch
                      ? palette.successContainer.withValues(alpha: 0.45)
                      : palette.errorContainer.withValues(alpha: 0.55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  leading: Icon(
                    a.isMatch
                        ? Icons.verified_outlined
                        : Icons.warning_amber_rounded,
                    color: a.isMatch ? palette.success : palette.error,
                  ),
                  title: Text(
                    '${a.orderCode} • ${a.customerName}',
                    style: AppText.titleMd(ctx),
                  ),
                  subtitle: Text(a.aiNotes, style: AppText.bodyMd(ctx)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    onNavigateTab(3);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.md),
            ],

            if (recentOrders.isNotEmpty) ...[
              Text(
                'Aktivitas Pesanan Terbaru',
                style: AppText.labelLg(ctx, color: palette.primary),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final o in recentOrders) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 2,
                  ),
                  tileColor: palette.surfaceLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: palette.outlineVariant),
                  ),
                  leading: Icon(
                    o.isPaid ? Icons.check_circle_outline : Icons.schedule,
                    color: o.isPaid ? palette.success : palette.warning,
                  ),
                  title: Text(
                    '${o.orderCode} • ${o.customerName}',
                    style: AppText.labelLg(ctx),
                  ),
                  subtitle: Text(
                    '${o.paymentMethod.label} • ${o.paymentStatus} • ${o.normalizedStatus} • ${formatRupiah(o.totalAmount)}',
                    style: AppText.bodyMd(ctx),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    onNavigateTab(3);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.md),
            ],

            if (attention.isNotEmpty) ...[
              Text(
                'Peringatan Stok (${attention.length})',
                style: AppText.labelLg(ctx, color: palette.primary),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final p in attention.take(4)) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 2,
                  ),
                  tileColor: palette.surfaceLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: palette.outlineVariant),
                  ),
                  leading: Icon(
                    p.readyStock <= 0
                        ? Icons.error_outline
                        : Icons.warning_amber_rounded,
                    color: p.readyStock <= 0 ? palette.error : palette.warning,
                  ),
                  title: Text(p.nama, style: AppText.labelLg(ctx)),
                  subtitle: Text(
                    'Sisa siap jual: ${p.readyStock} ${p.satuan}',
                    style: AppText.bodyMd(ctx),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    onNavigateTab(1);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ],
        ),
      );
    },
  );
}
