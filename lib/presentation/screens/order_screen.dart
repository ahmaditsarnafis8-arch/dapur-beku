import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/hitl_approval.dart';
import '../../data/models/order_record.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({
    super.key,
    required this.controller,
    this.onNotificationTap,
  });

  final AppController controller;
  final VoidCallback? onNotificationTap;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  String _filter = 'semua';

  @override
  Widget build(BuildContext context) {
    final orders = widget.controller.activeOrders;
    final dikemasCount = orders
        .where((o) => o.normalizedStatus == 'Dikemas')
        .length;
    final siapCount = orders
        .where((o) => o.normalizedStatus == 'Siap Kirim')
        .length;
    final selesaiCount = orders
        .where((o) => o.normalizedStatus == 'Selesai')
        .length;

    final filtered = orders.where((o) {
      return switch (_filter) {
        'dikemas' => o.normalizedStatus == 'Dikemas',
        'siap' => o.normalizedStatus == 'Siap Kirim',
        'selesai' => o.normalizedStatus == 'Selesai',
        _ => true,
      };
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          FrostHeader(
            storeName: widget.controller.settings.storeName,
            hasUnreadAlert: widget.controller.pendingApprovals.isNotEmpty,
            onNotificationTap: widget.onNotificationTap,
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
                Text('Rekap Order', style: AppText.headlineMd()),
                const SizedBox(height: AppSpacing.md),

                // Ringkasan Order
                SurfaceCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total Pendapatan', style: AppText.labelMd()),
                            const SizedBox(height: 2),
                            Text(
                              formatRupiah(widget.controller.totalRevenue),
                              style: AppText.monoMd(
                                color: AppColors.primary,
                                size: 18,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${orders.length}',
                              style: AppText.headlineMd(
                                color: AppColors.primary,
                              ),
                            ),
                            Text('Order Masuk', style: AppText.labelSm()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _Chip(
                        label: 'Semua (${orders.length})',
                        selected: _filter == 'semua',
                        onTap: () => setState(() => _filter = 'semua'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _Chip(
                        label: 'Dikemas ($dikemasCount)',
                        selected: _filter == 'dikemas',
                        onTap: () => setState(() => _filter = 'dikemas'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _Chip(
                        label: 'Siap Kirim ($siapCount)',
                        selected: _filter == 'siap',
                        onTap: () => setState(() => _filter = 'siap'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _Chip(
                        label: 'Selesai ($selesaiCount)',
                        selected: _filter == 'selesai',
                        onTap: () => setState(() => _filter = 'selesai'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (filtered.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada pesanan',
                    subtitle: 'Pesanan yang masuk dari bot WhatsApp akan tampil otomatis di sini.',
                  )
                else
                  for (final order in filtered) ...[
                    _OrderCard(
                      order: order,
                      approval: widget.controller.pendingApprovalForOrder(
                        order.id,
                      ),
                      controller: widget.controller,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceLowest,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: AppColors.outlineVariant),
        ),
        child: Text(
          label,
          style: AppText.labelMd(
            color: selected ? AppColors.onPrimary : AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.approval,
    required this.controller,
  });

  final OrderRecord order;
  final HitlApproval? approval;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final status = order.normalizedStatus;
    final (icon, tone) = switch (status) {
      'Siap Kirim' => (Icons.check_circle_outline, BadgeTone.success),
      'Selesai' => (Icons.done_all, BadgeTone.info),
      _ => (Icons.schedule, BadgeTone.warning),
    };

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.customerName} (WA)',
                      style: AppText.titleMd(),
                    ),
                    Text(
                      '${order.orderCode} • ${order.paymentMethod} • ${order.paymentStatus}',
                      style: AppText.labelSm(
                        color: order.isPaid
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(label: status, icon: icon, tone: tone),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(order.itemsSummary, style: AppText.bodyMd()),
          if (approval != null && approval!.aiNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: approval!.isMatch
                    ? AppColors.successContainer
                    : AppColors.errorContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                approval!.aiNotes,
                style: AppText.labelMd(
                  color: approval!.isMatch
                      ? AppColors.onSuccessContainer
                      : AppColors.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Masuk ${formatTime(order.createdAt)} • ${order.deliveryMethod}',
                style: AppText.monoMd(),
              ),
              Text(
                formatRupiah(order.totalAmount),
                style: AppText.monoMd(
                  color: AppColors.primary,
                  weight: FontWeight.w700,
                  size: 14,
                ),
              ),
            ],
          ),
          if (status != 'Selesai') ...[
            const SizedBox(height: AppSpacing.md),
            Builder(
              builder: (context) {
                final isAmountShort =
                    !order.isCash &&
                    !order.isPaid &&
                    approval != null &&
                    !approval!.isMatch;
                return Row(
                  children: [
                    if (status == 'Dikemas')
                      Expanded(
                        child: FilledButton.icon(
                          style: isAmountShort
                              ? FilledButton.styleFrom(
                                  backgroundColor: AppColors.surfaceHigh,
                                  foregroundColor: AppColors.onSurfaceVariant,
                                )
                              : null,
                          onPressed: () async {
                            if (isAmountShort) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Nominal transfer kurang (terbaca ${formatRupiah(approval!.detectedAmount)} dari ${formatRupiah(approval!.expectedAmount)}). Tidak dapat di-approve!',
                                  ),
                                ),
                              );
                              return;
                            }
                            final err = await controller.approveOrder(order);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  err ??
                                      'Order ${order.orderCode} disetujui & siap kirim.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 18,
                          ),
                          label: Text(
                            isAmountShort
                                ? 'Nominal Kurang'
                                : (order.isPaid
                                      ? 'Tandai Siap Kirim'
                                      : 'Approve'),
                          ),
                        ),
                      )
                    else if (status == 'Siap Kirim')
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final err = await controller.advanceOrderStatus(
                              order.id,
                              'Selesai',
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  err ?? 'Order ${order.orderCode} selesai.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.done_all, size: 18),
                          label: const Text('Tandai Selesai'),
                        ),
                      ),
                    if (isAmountShort) ...[
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton(
                        onPressed: () async {
                          final err = await controller.rejectHitl(
                            approval!,
                            'Nominal transfer kurang',
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ??
                                    'Bukti transfer ${order.orderCode} ditolak.',
                              ),
                            ),
                          );
                        },
                        child: const Text('Tolak'),
                      ),
                    ],
                    if (approval?.proofImageUrl != null &&
                        approval!.proofImageUrl!.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showProofDialog(context, approval!.proofImageUrl!),
                        icon: const Icon(Icons.receipt_outlined, size: 18),
                        label: const Text('Bukti'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  void _showProofDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.md),
              ),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Gagal memuat foto bukti transfer.'),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }
}
