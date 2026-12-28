import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/hitl_approval.dart';
import '../../data/models/order_record.dart';
import '../../data/models/product.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/payment_widgets.dart';
import '../widgets/tab_entrance.dart';

class BerandaScreen extends StatelessWidget {
  const BerandaScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    this.onNotificationTap,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback? onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final attention = controller.attentionProducts;
    final deliveries = controller.todayDeliveries;
    final approvals = controller.pendingApprovals;
    final restocks = controller.restockAlerts;
    var staggerIdx = 1;
    final approvalsStep = approvals.isNotEmpty ? staggerIdx++ : 0;
    final stockStep = staggerIdx++;
    final deliveryStep = staggerIdx++;
    final restockStep = staggerIdx;

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          StaggerItem(
            index: 0,
            child: FrostHeader(
              storeName: controller.settings.storeName,
              bottomChild: _SummaryCard(controller: controller),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              AppSpacing.xl,
              AppSpacing.pageMargin,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (controller.errorMessage != null) ...[
                  _ErrorBanner(
                    message: controller.errorMessage!,
                    onRetry: controller.refresh,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // Antrean Konfirmasi Bukti Transfer (HITL)
                if (approvals.isNotEmpty) ...[
                  StaggerItem(
                    index: approvalsStep,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SectionHeader(
                          title: 'Perlu Konfirmasi Bayar (${approvals.length})',
                          actionLabel: 'Lihat Pesanan',
                          onAction: () => onNavigateTab(3),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        for (final a in approvals.take(3)) ...[
                          _HitlCard(approval: a, controller: controller),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ],

                // Section 1: Stok Perlu Perhatian
                StaggerItem(
                  index: stockStep,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionHeader(
                        title: 'Stok Perlu Perhatian',
                        actionLabel: 'Semua Stok',
                        onAction: () => onNavigateTab(1),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (attention.isEmpty)
                        const EmptyStateCard(
                          icon: Icons.check_circle_outline,
                          title: 'Semua stok aman',
                          subtitle: 'Belum ada produk yang habis atau menipis.',
                        )
                      else
                        SurfaceCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < attention.take(4).length;
                                i++
                              ) ...[
                                if (i > 0) const Divider(),
                                _StockAttentionRow(
                                  product: attention[i],
                                  onTap: () => onNavigateTab(1),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Section 2: Jadwal Kirim Hari Ini
                StaggerItem(
                  index: deliveryStep,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SectionHeader(
                        title: 'Jadwal Kirim Hari Ini',
                        actionLabel: 'Lihat Jadwal',
                        onAction: () => onNavigateTab(4),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (deliveries.isEmpty)
                        const EmptyStateCard(
                          icon: Icons.local_shipping_outlined,
                          title: 'Belum ada pengiriman hari ini',
                          subtitle:
                              'Pesanan dengan jadwal hari ini akan tampil di sini.',
                        )
                      else
                        for (final order in deliveries.take(3)) ...[
                          SurfaceCard(
                            onTap: () => onNavigateTab(3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            order.scheduledTime.isEmpty
                                                ? formatTime(order.createdAt)
                                                : order.scheduledTime,
                                            style: AppText.monoMd(
                                              context,
                                              color: palette.primary,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              '${order.customerName} (WA)',
                                              style: AppText.titleMd(context),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          DeliveryTypePill(order: order),
                                          if (order.isDeliveryOrder &&
                                              order.scheduledDateTime != null)
                                            DeliveryCountdownBadge(
                                              targetTime:
                                                  order.scheduledDateTime!,
                                              timeLabel:
                                                  order.formattedScheduledTime,
                                              compact: true,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        order.itemsSummary,
                                        style: AppText.bodyMd(context),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                StatusPill(
                                  label: order.normalizedStatus,
                                  icon: order.normalizedStatus == 'Siap Kirim'
                                      ? Icons.check_circle_outline
                                      : Icons.schedule,
                                  tone: order.normalizedStatus == 'Siap Kirim'
                                      ? BadgeTone.success
                                      : BadgeTone.warning,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Section 3: Jadwal Restock
                StaggerItem(
                  index: restockStep,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Jadwal Isi Ulang', style: AppText.titleMd(context)),
                      const SizedBox(height: AppSpacing.md),
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: palette.secondaryContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.inventory_outlined,
                                    color: palette.onSecondaryContainer,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Belanja Pemasok Utama',
                                        style: AppText.titleMd(context),
                                      ),
                                      Text(
                                        restocks.isEmpty
                                            ? 'Stok terpantau aman'
                                            : '${restocks.length} saran isi ulang aktif dari AI',
                                        style: AppText.bodyMd(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              attention.isEmpty
                                  ? 'Belum ada produk habis atau menipis yang perlu dibeli.'
                                  : '${attention.length} produk yang habis & menipis sudah masuk catatan isi ulang.',
                              style: AppText.bodyMd(
                                context,
                                color: palette.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => onNavigateTab(1),
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 18,
                                    ),
                                    label: const Text('Tambah Stok'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: palette.secondaryContainer,
                                    foregroundColor:
                                        palette.onSecondaryContainer,
                                  ),
                                  onPressed: () => onNavigateTab(4),
                                  child: const Text('Atur Isi Ulang'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Pendapatan', style: AppText.labelMd(context)),
              Text(
                formatRupiah(controller.totalRevenue),
                style: AppText.monoMd(
                  context,
                  color: palette.primary,
                  size: 15,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Pesanan Masuk',
                  value: '${controller.activeOrders.length}',
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: _MetricTile(
                  label: 'Perlu Dikemas',
                  value: '${controller.toPackCount}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: context.palette.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.labelSm(context)),
          const SizedBox(height: 1),
          Text(
            value,
            style: AppText.displayMobile(context).copyWith(
              fontSize: 22,
              height: 26 / 22,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(title, style: AppText.titleMd(context))),
        TextButton.icon(
          onPressed: onAction,
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.chevron_right, size: 18),
          label: Text(actionLabel),
        ),
      ],
    );
  }
}

class _StockAttentionRow extends StatelessWidget {
  const _StockAttentionRow({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOut = product.status == StockStatus.habis;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.nama, style: AppText.titleMd(context)),
                  const SizedBox(height: 2),
                  Text(
                    'Sisa ${product.readyStock} ${product.satuan} • Dipesan ${product.bookedStock}',
                    style: AppText.monoMd(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StatusPill(
              label: isOut ? 'Habis' : 'Menipis',
              icon: isOut ? Icons.error_outline : Icons.warning_amber_rounded,
              tone: isOut ? BadgeTone.error : BadgeTone.warning,
            ),
          ],
        ),
      ),
    );
  }
}

class _HitlCard extends StatelessWidget {
  const _HitlCard({required this.approval, required this.controller});

  final HitlApproval approval;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final order = controller.orderById(approval.orderId);
    final orderTotal = order?.totalAmount ?? approval.expectedAmount;
    final canApprove = approval.isExactMatchFor(orderTotal);
    final disabledLabel =
        approval.detectedAmount > 0 && approval.detectedAmount < orderTotal
        ? 'Nominal kurang'
        : 'Nominal sesuai belum cocok';
    final disabledReason = approval.rejectReasonOrSuggestedFor(orderTotal);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${approval.orderCode} • ${approval.customerName}',
                  style: AppText.titleMd(context),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  PaymentMethodPill(
                    method: order?.paymentMethod ?? PaymentMethod.transfer,
                  ),
                  StatusPill(
                    label: approval.statusCocok,
                    icon: canApprove
                        ? Icons.verified_outlined
                        : Icons.warning_amber_rounded,
                    tone: canApprove ? BadgeTone.success : BadgeTone.error,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(approval.itemsSummary, style: AppText.bodyMd(context)),
          if (approval.aiNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              approval.aiNotes,
              style: AppText.labelMd(
                context,
                color: canApprove
                    ? palette.onSuccessContainer
                    : palette.onErrorContainer,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tagihan ${formatRupiah(orderTotal)}',
                style: AppText.monoMd(context),
              ),
              Text(
                'Terbaca ${formatRupiah(approval.detectedAmount)}',
                style: AppText.monoMd(
                  context,
                  color: palette.primary,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: canApprove
                    ? FilledButton.icon(
                        onPressed: () async {
                          final err = await controller.approveHitlOnly(
                            approval,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ??
                                    'Pembayaran ${approval.orderCode} disetujui (LUNAS).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Terima'),
                      )
                    : DisabledTapButton(
                        label: disabledLabel,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                disabledReason.isEmpty
                                    ? 'Nominal transfer belum cocok.'
                                    : disabledReason,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => _showRejectDialog(context, orderTotal),
                child: const Text('Tolak'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(BuildContext context, int orderTotal) async {
    final reasonCtrl = TextEditingController(
      text: approval.rejectReasonOrSuggestedFor(orderTotal),
    );
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Bukti Transfer'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Alasan penolakan',
            hintText: 'Contoh: Nominal kurang Rp.5.000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final err = await controller.rejectHitl(approval, reasonCtrl.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err ?? 'Bukti transfer ditolak.')),
        );
      }
    }
    reasonCtrl.dispose();
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: palette.onErrorContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.bodyMd(context, color: palette.onErrorContainer),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
