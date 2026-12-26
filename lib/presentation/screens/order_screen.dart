import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/hitl_approval.dart';
import '../../data/models/order_record.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/payment_widgets.dart';
import '../widgets/tab_entrance.dart';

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
    final palette = context.palette;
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
          StaggerItem(
            index: 0,
            child: FrostHeader(storeName: widget.controller.settings.storeName),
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
                StaggerItem(
                  index: 1,
                  child: Text(
                    'Rekap Order',
                    style: AppText.headlineMd(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Ringkasan Order
                StaggerItem(
                  index: 2,
                  child: SurfaceCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Pendapatan',
                                style: AppText.labelMd(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatRupiah(widget.controller.totalRevenue),
                                style: AppText.monoMd(
                                  context,
                                  color: palette.primary,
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
                            color: palette.surfaceLow,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${orders.length}',
                                style: AppText.headlineMd(
                                  context,
                                  color: palette.primary,
                                ),
                              ),
                              Text(
                                'Order Masuk',
                                style: AppText.labelSm(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                StaggerItem(
                  index: 3,
                  child: SingleChildScrollView(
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
                ),
                const SizedBox(height: AppSpacing.lg),

                if (filtered.isEmpty)
                  const StaggerItem(
                    index: 4,
                    child: EmptyStateCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'Belum ada pesanan',
                      subtitle:
                          'Pesanan yang masuk dari bot WhatsApp akan tampil otomatis di sini.',
                    ),
                  )
                else
                  for (var i = 0; i < filtered.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final card = _OrderCard(
                          order: filtered[i],
                          pendingApproval: widget.controller
                              .pendingApprovalForOrder(filtered[i].id),
                          latestApproval: widget.controller
                              .latestApprovalForOrder(filtered[i].id),
                          controller: widget.controller,
                        );
                        return i < 2
                            ? StaggerItem(index: 4 + i, child: card)
                            : card;
                      },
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
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceLowest,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: palette.outlineVariant),
        ),
        child: Text(
          label,
          style: AppText.labelMd(
            context,
            color: selected ? palette.onPrimary : palette.onSurface,
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.pendingApproval,
    required this.latestApproval,
    required this.controller,
  });

  final OrderRecord order;
  final HitlApproval? pendingApproval;
  final HitlApproval? latestApproval;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final status = order.normalizedStatus;
    final (icon, tone) = switch (status) {
      'Siap Kirim' => (Icons.check_circle_outline, BadgeTone.success),
      'Selesai' => (Icons.done_all, BadgeTone.info),
      _ => (Icons.schedule, BadgeTone.warning),
    };
    final displayApproval = pendingApproval ?? latestApproval;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.customerName} (WA)',
                      style: AppText.titleMd(context),
                    ),
                    Text(
                      '${order.orderCode} • ${order.paymentStatus}',
                      style: AppText.labelSm(
                        context,
                        color: order.isPaid
                            ? palette.success
                            : (order.isCashOnDelivery
                                  ? palette.warning
                                  : palette.secondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(label: status, icon: icon, tone: tone),
                  const SizedBox(height: AppSpacing.xs),
                  PaymentMethodPill(
                    method: order.paymentMethod,
                    isCod: order.isCashOnDelivery,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DeliveryTypePill(order: order),
              if (order.isDeliveryOrder &&
                  status != 'Selesai' &&
                  order.scheduledDateTime != null)
                DeliveryCountdownBadge(
                  targetTime: order.scheduledDateTime!,
                  timeLabel: order.formattedScheduledTime,
                )
              else if (order.isDeliveryOrder &&
                  order.formattedScheduledTime.isNotEmpty)
                StatusPill(
                  label: 'Target ${order.formattedScheduledTime}',
                  icon: Icons.schedule_rounded,
                  tone: BadgeTone.info,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(order.itemsSummary, style: AppText.bodyMd(context)),
          if (displayApproval != null &&
              displayApproval.aiNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: displayApproval.isExactMatchFor(order.totalAmount)
                    ? palette.successContainer
                    : palette.errorContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                displayApproval.aiNotes,
                style: AppText.labelMd(
                  context,
                  color: displayApproval.isExactMatchFor(order.totalAmount)
                      ? palette.onSuccessContainer
                      : palette.onErrorContainer,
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
                style: AppText.monoMd(context),
              ),
              Text(
                formatRupiah(order.totalAmount),
                style: AppText.monoMd(
                  context,
                  color: palette.primary,
                  weight: FontWeight.w700,
                  size: 14,
                ),
              ),
            ],
          ),
          if (status != 'Selesai') ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (status == 'Dikemas')
                  Expanded(child: _buildDikemasAction(context))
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
                      label: Text(
                        order.isCash
                            ? 'Tandai Selesai (uang diterima)'
                            : 'Tandai Selesai',
                      ),
                    ),
                  ),
                if (displayApproval?.proofImageUrl != null &&
                    displayApproval!.proofImageUrl!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () => _showProofDialog(
                      context,
                      displayApproval.proofImageUrl!,
                    ),
                    icon: const Icon(Icons.receipt_outlined, size: 18),
                    label: const Text('Bukti'),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDikemasAction(BuildContext context) {
    if (order.isCash || order.isPaid) {
      return FilledButton.icon(
        onPressed: () async {
          final err = await controller.approveOrder(order);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                err ?? 'Order ${order.orderCode} ditandai siap kirim.',
              ),
            ),
          );
        },
        icon: const Icon(Icons.check_circle_outline, size: 18),
        label: const Text('Tandai Siap Kirim'),
      );
    }

    final pending = pendingApproval;
    if (pending != null && pending.isExactMatchFor(order.totalAmount)) {
      return FilledButton.icon(
        onPressed: () async {
          final err = await controller.approveOrder(order);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                err ?? 'Order ${order.orderCode} disetujui & siap kirim.',
              ),
            ),
          );
        },
        icon: const Icon(Icons.check_circle_outline, size: 18),
        label: const Text('Approve'),
      );
    }

    final latest = latestApproval;
    final String label;
    final String reason;
    if (latest == null) {
      label = 'Menunggu bukti transfer';
      reason = 'Belum ada bukti transfer dari pembeli.';
    } else if (latest.detectedAmount > 0 &&
        latest.detectedAmount < order.totalAmount) {
      label = 'Nominal kurang';
      reason = latest.rejectReasonOrSuggestedFor(order.totalAmount);
    } else {
      label = 'Nominal sesuai belum cocok';
      final raw = latest.rejectReasonOrSuggestedFor(order.totalAmount);
      reason = raw.isEmpty ? 'Nominal bukti transfer belum cocok.' : raw;
    }

    return DisabledTapButton(
      label: label,
      onTap: () {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(reason)));
      },
    );
  }

  void _showProofDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        clipBehavior: Clip.antiAlias,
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
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  );
                },
                errorBuilder: (errCtx, __, ___) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat foto bukti transfer.',
                    style: AppText.bodyMd(errCtx),
                  ),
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
