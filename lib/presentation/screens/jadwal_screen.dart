import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/order_record.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/payment_widgets.dart';
import '../widgets/tab_entrance.dart';

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({
    super.key,
    required this.controller,
    this.onNotificationTap,
  });

  final AppController controller;
  final VoidCallback? onNotificationTap;

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  bool _showKirim = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheduledOrders =
        widget.controller.activeOrders
            .where((o) => o.isConfirmed && o.normalizedStatus != 'Selesai')
            .toList()
          ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    final restocks = widget.controller.restockAlerts;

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal Kirim & Restock',
                        style: AppText.headlineMd(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Atur pengiriman pelanggan dan belanja stok',
                        style: AppText.bodyMd(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Segmented Switch
                StaggerItem(
                  index: 2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentButton(
                            label: 'Jadwal Kirim',
                            selected: _showKirim,
                            onTap: () => setState(() => _showKirim = true),
                          ),
                        ),
                        Expanded(
                          child: _SegmentButton(
                            label: 'Jadwal Restock',
                            selected: !_showKirim,
                            onTap: () => setState(() => _showKirim = false),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (_showKirim) ...[
                  if (scheduledOrders.isEmpty)
                    const StaggerItem(
                      index: 3,
                      child: EmptyStateCard(
                        icon: Icons.calendar_today_outlined,
                        title: 'Tidak ada jadwal kirim aktif',
                        subtitle:
                            'Semua pesanan terjadwal sudah selesai dikirim.',
                      ),
                    )
                  else
                    for (var i = 0; i < scheduledOrders.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final card = _DeliveryCard(
                            order: scheduledOrders[i],
                            controller: widget.controller,
                          );
                          return i < 3
                              ? StaggerItem(index: 3 + i, child: card)
                              : card;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                ] else ...[
                  if (restocks.isEmpty)
                    const StaggerItem(
                      index: 3,
                      child: EmptyStateCard(
                        icon: Icons.inventory_2_outlined,
                        title: 'Belum ada saran restock',
                        subtitle:
                            'AI akan otomatis mencatat produk saat stok menyentuh batas minimum.',
                      ),
                    )
                  else
                    for (var i = 0; i < restocks.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final alert = restocks[i];
                          final card = SurfaceCard(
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
                                            alert.productName,
                                            style: AppText.titleMd(context),
                                          ),
                                          Text(
                                            'Sisa ${alert.currentAvailable} • Rekomendasi +${alert.recommendedRestockQty}',
                                            style: AppText.monoMd(
                                              context,
                                              color: palette.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  alert.aiReason,
                                  style: AppText.bodyMd(context),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () async {
                                      final err = await widget.controller
                                          .applyRestockAlert(alert.id);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ??
                                                'Stok ${alert.productName} ditambah +${alert.recommendedRestockQty}.',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'Tambah Stok (+${alert.recommendedRestockQty})',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                          return i < 3
                              ? StaggerItem(index: 3 + i, child: card)
                              : card;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? palette.surfaceLowest : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppText.labelLg(
            context,
            color: selected ? palette.primary : palette.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order, required this.controller});

  final OrderRecord order;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isReady = order.normalizedStatus == 'Siap Kirim';
    final dayLabel = relativeDayLabel(order.scheduledDate);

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
                    Row(
                      children: [
                        Text(
                          '$dayLabel • ${order.scheduledTime}',
                          style: AppText.monoMd(
                            context,
                            color: palette.primary,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.customerName} (WA)',
                      style: AppText.titleMd(context),
                    ),
                    Text(
                      order.deliveryNotes.isEmpty
                          ? order.deliveryMethod
                          : '${order.deliveryMethod} • ${order.deliveryNotes}',
                      style: AppText.bodyMd(context),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(
                    label: order.normalizedStatus,
                    icon: isReady ? Icons.check_circle_outline : Icons.schedule,
                    tone: isReady ? BadgeTone.success : BadgeTone.warning,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  PaymentMethodPill(method: order.paymentMethod),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            order.itemsSummary,
            style: AppText.bodyMd(context, color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: isReady
                ? FilledButton(
                    onPressed: () async {
                      final err = await controller.advanceOrderStatus(
                        order.id,
                        'Selesai',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ??
                                'Order ${order.orderCode} ditandai terkirim.',
                          ),
                        ),
                      );
                    },
                    child: Text(
                      order.isCash
                          ? 'Tandai Selesai (uang diterima)'
                          : 'Tandai Terkirim',
                    ),
                  )
                : FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.secondaryContainer,
                      foregroundColor: palette.onSecondaryContainer,
                    ),
                    onPressed: () async {
                      final err = await controller.approveOrder(order);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ??
                                'Order ${order.orderCode} ditandai siap kirim.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Tandai Siap Kirim'),
                  ),
          ),
        ],
      ),
    );
  }
}
