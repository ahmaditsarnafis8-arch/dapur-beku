import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/order_record.dart';
import 'app_chrome.dart';

/// Badge metode pembayaran Cash/COD/Transfer memakai StatusPill bertoken.
class PaymentMethodPill extends StatelessWidget {
  const PaymentMethodPill({
    super.key,
    required this.method,
    this.isCod = false,
  });

  final PaymentMethod method;
  final bool isCod;

  @override
  Widget build(BuildContext context) {
    if (isCod) {
      return const StatusPill(
        label: 'COD • Cash',
        icon: Icons.payments_outlined,
        tone: BadgeTone.warning,
      );
    }
    return switch (method) {
      PaymentMethod.cash => const StatusPill(
        label: 'Cash',
        icon: Icons.payments_outlined,
        tone: BadgeTone.success,
      ),
      PaymentMethod.transfer => const StatusPill(
        label: 'Transfer',
        icon: Icons.account_balance_outlined,
        tone: BadgeTone.info,
      ),
    };
  }
}

/// Label pembeda yang jelas antara pesanan Diantar dan Diambil.
class DeliveryTypePill extends StatelessWidget {
  const DeliveryTypePill({super.key, required this.order});

  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    if (order.isDeliveryOrder) {
      return const StatusPill(
        label: 'Diantar',
        icon: Icons.delivery_dining_rounded,
        tone: BadgeTone.info,
      );
    }
    return const StatusPill(
      label: 'Diambil',
      icon: Icons.storefront_outlined,
      tone: BadgeTone.success,
    );
  }
}

/// Indikator hitung mundur minimalis & aesthetic dengan titik kedip halus
/// untuk pesanan yang wajib diantarkan sesuai waktu pilihan pembeli.
class DeliveryCountdownBadge extends StatefulWidget {
  const DeliveryCountdownBadge({
    super.key,
    required this.targetTime,
    required this.timeLabel,
    this.compact = false,
  });

  final DateTime targetTime;
  final String timeLabel;
  final bool compact;

  @override
  State<DeliveryCountdownBadge> createState() => _DeliveryCountdownBadgeState();
}

class _DeliveryCountdownBadgeState extends State<DeliveryCountdownBadge>
    with SingleTickerProviderStateMixin {
  Timer? _ticker;
  AnimationController? _blinkCtrl;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBlink();
  }

  void _syncBlink() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _blinkCtrl?.stop();
      _blinkCtrl?.dispose();
      _blinkCtrl = null;
      return;
    }
    _blinkCtrl ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _blinkCtrl?.dispose();
    super.dispose();
  }

  String _formatRemaining(Duration diff) {
    final isPast = diff.isNegative;
    final abs = diff.abs();
    if (abs.inSeconds < 60) {
      return isPast ? 'Sekarang' : '${abs.inSeconds}d lagi';
    }
    final days = abs.inDays;
    final hours = abs.inHours % 24;
    final minutes = abs.inMinutes % 60;
    final seconds = abs.inSeconds % 60;

    final String body;
    if (days > 0) {
      body = '${days}h ${hours}j';
    } else if (hours > 0) {
      body = '${hours}j ${minutes}m';
    } else {
      body = '${minutes}m ${seconds.toString().padLeft(2, '0')}d';
    }
    return isPast ? 'Lewat $body' : body;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final diff = widget.targetTime.difference(_now);
    final isUrgent = diff.inMinutes <= 15;
    final isSoon = !isUrgent && diff.inMinutes <= 60;

    final (bg, fg, border, dotColor) = isUrgent
        ? (
            palette.errorContainer.withValues(alpha: 0.85),
            palette.onErrorContainer,
            palette.error.withValues(alpha: 0.35),
            palette.error,
          )
        : (isSoon
              ? (
                  palette.warningContainer.withValues(alpha: 0.85),
                  palette.onWarningContainer,
                  palette.warning.withValues(alpha: 0.35),
                  palette.warning,
                )
              : (
                  palette.secondaryContainer.withValues(alpha: 0.78),
                  palette.onSecondaryContainer,
                  palette.primary.withValues(alpha: 0.18),
                  palette.primary,
                ));

    final remainingText = _formatRemaining(diff);
    final displayText = widget.compact
        ? '${widget.timeLabel} • $remainingText'
        : 'Antar ${widget.timeLabel} • $remainingText';

    Widget dot = Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dotColor,
        boxShadow: [
          BoxShadow(
            color: dotColor.withValues(alpha: 0.45),
            blurRadius: 4,
          ),
        ],
      ),
    );

    if (_blinkCtrl != null) {
      dot = AnimatedBuilder(
        animation: _blinkCtrl!,
        builder: (context, child) {
          final eased = Curves.easeInOutSine.transform(_blinkCtrl!.value);
          return Opacity(opacity: 0.28 + 0.72 * eased, child: child);
        },
        child: dot,
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot,
          const SizedBox(width: 6),
          Text(
            displayText,
            style: AppText.monoMd(
              context,
              color: fg,
              size: 11,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol aksi yang tampil nonaktif secara visual namun tetap menangkap ketukan
/// untuk menampilkan pesan penyebabnya lewat snackbar (keputusan D3).
class DisabledTapButton extends StatelessWidget {
  const DisabledTapButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.lock_outline,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: palette.surfaceContainer,
        foregroundColor: palette.outline,
        elevation: 0,
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
