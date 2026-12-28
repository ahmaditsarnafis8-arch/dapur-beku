import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/app_notification.dart';
import '../../state/notification_controller.dart';
import 'app_chrome.dart';

/// Menyediakan akses `NotificationController` dan navigator tab ke `FrostHeader`
/// di seluruh 5 tab tanpa duplikasi parameter antar layar.
class NotificationScope extends InheritedNotifier<NotificationController> {
  const NotificationScope({
    super.key,
    required NotificationController controller,
    required this.onNavigateTab,
    required super.child,
  }) : super(notifier: controller);

  final ValueChanged<int> onNavigateTab;

  static NotificationScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<NotificationScope>();
  }
}

Future<void> showNotificationCenterSheet(
  BuildContext context, {
  required NotificationController controller,
  required ValueChanged<int> onNavigateTab,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _NotificationCenterSheet(
      controller: controller,
      onNavigateTab: onNavigateTab,
      parentMessenger: messenger,
    ),
  );
}

class _NotificationCenterSheet extends StatelessWidget {
  const _NotificationCenterSheet({
    required this.controller,
    required this.onNavigateTab,
    this.parentMessenger,
  });

  final NotificationController controller;
  final ValueChanged<int> onNavigateTab;
  final ScaffoldMessengerState? parentMessenger;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: SizedBox(
        height: maxHeight,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final items = controller.notifications;
            final unreadCount = controller.unreadCount;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    0,
                    AppSpacing.pageMargin,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notifikasi',
                              style: AppText.headlineMd(context),
                            ),
                            Text(
                              unreadCount == 0
                                  ? 'Semua notifikasi sudah dibaca'
                                  : '$unreadCount belum dibaca',
                              style: AppText.bodyMd(context),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: unreadCount == 0
                            ? null
                            : () async {
                                await controller.markAllAsRead();
                                final err = controller.errorMessage;
                                if (err != null) {
                                  parentMessenger?.showSnackBar(
                                    SnackBar(content: Text(err)),
                                  );
                                }
                              },
                        child: const Text('Tandai semua dibaca'),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: controller.isLoading && items.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(AppSpacing.pageMargin),
                          children: const [
                            EmptyStateCard(
                              icon: Icons.notifications_none_outlined,
                              title: 'Belum ada notifikasi',
                              subtitle:
                                  'Notifikasi pesanan baru, diterima, selesai, dan selisih pembayaran akan tampil di sini.',
                            ),
                          ],
                        )
                      : RefreshIndicator(
                          onRefresh: controller.refresh,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(
                              AppSpacing.pageMargin,
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              final notif = items[index];
                              return _NotificationTile(
                                notification: notif,
                                onTap: () async {
                                  await controller.markAsRead(notif);
                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                  onNavigateTab(notif.targetTab);
                                },
                              );
                            },
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, icon, tone) = switch (notification.type) {
      NotificationType.orderNew => (
        'Masuk',
        Icons.shopping_bag_outlined,
        BadgeTone.info,
      ),
      NotificationType.orderAccepted => (
        'Diterima',
        Icons.check_circle_outline,
        BadgeTone.success,
      ),
      NotificationType.orderCompleted => (
        'Selesai',
        Icons.done_all,
        BadgeTone.info,
      ),
      NotificationType.paymentMismatch => (
        'Selisih',
        Icons.warning_amber_rounded,
        BadgeTone.error,
      ),
    };

    final palette = context.palette;
    final localTime = notification.createdAt.toLocal();
    final timeText =
        '${relativeDayLabel(localTime)} • ${formatTime(localTime)}';

    return Container(
      decoration: BoxDecoration(
        color: notification.isRead
            ? palette.surfaceLowest
            : palette.secondaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: notification.isRead
              ? palette.outlineVariant
              : palette.secondary.withValues(alpha: 0.45),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusPill(label: label, icon: icon, tone: tone),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        timeText,
                        style: AppText.labelSm(context),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    if (!notification.isRead) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: palette.secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(notification.title, style: AppText.titleMd(context)),
                const SizedBox(height: 2),
                Text(notification.body, style: AppText.bodyMd(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
