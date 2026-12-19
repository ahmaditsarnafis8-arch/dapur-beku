import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models/order_record.dart';
import 'app_chrome.dart';

/// Badge metode pembayaran Cash/Transfer memakai StatusPill bertoken.
class PaymentMethodPill extends StatelessWidget {
  const PaymentMethodPill({super.key, required this.method});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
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
