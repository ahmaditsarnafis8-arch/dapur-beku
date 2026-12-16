import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/gopay_merchant_service.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _waPhoneCtrl = TextEditingController();
  final _personaCtrl = TextEditingController();
  bool _requestingCode = false;
  bool _savingPersona = false;

  @override
  void initState() {
    super.initState();
    _waPhoneCtrl.text = widget.controller.settings.waPhone;
    _personaCtrl.text = widget.controller.settings.aiPersona;
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_waPhoneCtrl.text.isEmpty &&
        widget.controller.settings.waPhone.isNotEmpty) {
      _waPhoneCtrl.text = widget.controller.settings.waPhone;
    }
    if (_personaCtrl.text.isEmpty &&
        widget.controller.settings.aiPersona.isNotEmpty) {
      _personaCtrl.text = widget.controller.settings.aiPersona;
    }
  }

  @override
  void dispose() {
    _waPhoneCtrl.dispose();
    _personaCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.settings;
    final p = widget.controller.profile;
    final ownerDisplay = (p?.ownerName?.isNotEmpty ?? false)
        ? '${p!.ownerName} • Pemilik'
        : 'Pemilik Toko';
    final monthly = widget.controller.monthlySalesSummary.entries.toList();

    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          FrostHeader(
            storeName: s.storeName,
            hasUnreadAlert: widget.controller.pendingApprovals.isNotEmpty,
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
                Text('Settings', style: AppText.headlineMd()),
                const SizedBox(height: AppSpacing.md),

                // Profil Penjual
                SurfaceCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          initialsOf(p?.ownerName ?? s.storeName),
                          style: AppText.titleMd(color: AppColors.onPrimary),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ownerDisplay, style: AppText.titleMd()),
                            Text(
                              '${s.storeName} • ${p?.email ?? ''}',
                              style: AppText.bodyMd(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Profil',
                        onPressed: () => _openEditProfileSheet(context),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Bot WhatsApp Penjual (Pairing Code Real-Time)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Bot WhatsApp Penjual', style: AppText.titleMd()),
                    StatusPill(
                      label: s.isWaConnected
                          ? 'Terhubung'
                          : (s.isWaPairing ? 'Menunggu Pairing' : 'Terputus'),
                      icon: s.isWaConnected
                          ? Icons.check_circle_outline
                          : Icons.link_off,
                      tone: s.isWaConnected
                          ? BadgeTone.success
                          : (s.isWaPairing
                                ? BadgeTone.warning
                                : BadgeTone.error),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.secondaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: const Icon(
                              Icons.smart_toy_outlined,
                              color: AppColors.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FrostBot WA Seller',
                                  style: AppText.titleMd(),
                                ),
                                Text(
                                  s.waPhone.isEmpty
                                      ? 'Belum ada nomor tertaut'
                                      : displayWaPhone(s.waPhone),
                                  style: AppText.monoMd(),
                                ),
                              ],
                            ),
                          ),
                          if (s.isWaConnected)
                            TextButton(
                              onPressed: () async {
                                final err = await widget.controller
                                    .requestWaDisconnect();
                                _snack(
                                  err ?? 'Permintaan putuskan WA dikirim.',
                                );
                              },
                              child: const Text('Putuskan'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Text('Tautkan Nomor Bot WA', style: AppText.labelLg()),
                      const SizedBox(height: 4),
                      Text(
                        'Masukkan nomor WhatsApp untuk mendapatkan kode tautan 8 digit dari server bot.',
                        style: AppText.bodyMd(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _waPhoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                hintText: '0812-3456-7890',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilledButton.icon(
                            onPressed: _requestingCode
                                ? null
                                : () async {
                                    setState(() => _requestingCode = true);
                                    final err = await widget.controller
                                        .requestWaPairing(_waPhoneCtrl.text);
                                    if (mounted) {
                                      setState(() => _requestingCode = false);
                                      _snack(
                                        err ?? 'Meminta kode pairing ke server bot...',
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.qr_code, size: 18),
                            label: const Text('Minta Kode'),
                          ),
                        ],
                      ),
                      if (s.waPairingCode.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    s.waPairingCode,
                                    style: AppText.monoMd(
                                      color: AppColors.primary,
                                      size: 22,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: s.waPairingCode),
                                      );
                                      _snack('Kode pairing disalin!');
                                    },
                                    icon: const Icon(Icons.copy, size: 16),
                                    label: const Text('Salin'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Buka WhatsApp > Perangkat Tertaut > Tautkan dengan nomor telepon, lalu masukkan kode di atas.',
                                style: AppText.labelMd(
                                  color: AppColors.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Preferensi Agent AI
                Text('Preferensi Agent AI', style: AppText.titleMd()),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Gaya Bahasa Bot', style: AppText.labelLg()),
                      const SizedBox(height: 4),
                      Text(
                        'Tulis gaya bahasa yang kamu inginkan. Perubahan langsung berlaku di chat WA berikutnya.',
                        style: AppText.bodyMd(),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _personaCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Ramah, santai, panggil Kak/Bunda, pakai sedikit emoji, jawab singkat.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _savingPersona
                              ? null
                              : () async {
                                  setState(() => _savingPersona = true);
                                  final err = await widget.controller
                                      .updateSettings({
                                        'ai_persona': _personaCtrl.text.trim(),
                                      });
                                  if (mounted) {
                                    setState(() => _savingPersona = false);
                                    _snack(
                                      err ?? 'Gaya bahasa bot diperbarui.',
                                    );
                                  }
                                },
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Simpan Gaya Bahasa'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Mode Respon Bot ke Pembeli',
                        style: AppText.labelLg(),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: ['Otomatis', 'Draft Dulu', 'Pantau Saja'].map(
                          (mode) {
                            final active = s.aiMode == mode;
                            return ChoiceChip(
                              label: Text(mode),
                              selected: active,
                              onSelected: (_) async {
                                final err = await widget.controller
                                    .updateSettings({'ai_mode': mode});
                                if (err != null) _snack(err);
                              },
                            );
                          },
                        ).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Alert Stok Berlebih & Habis',
                          style: AppText.labelLg(),
                        ),
                        subtitle: Text(
                          'Tampilkan saran AI di tombol AssistiveTouch',
                          style: AppText.bodyMd(),
                        ),
                        value: s.stockAlertEnabled,
                        onChanged: (v) => widget.controller.updateSettings({
                          'stock_alert_enabled': v,
                        }),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Deteksi Over-Orderan',
                          style: AppText.labelLg(),
                        ),
                        subtitle: Text(
                          'Batas antrean harian: ${s.dailyOrderLimit} order aktif',
                          style: AppText.bodyMd(),
                        ),
                        value: s.overOrderAlertEnabled,
                        onChanged: (v) => widget.controller.updateSettings({
                          'over_order_alert_enabled': v,
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Pembayaran untuk Pembeli
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pembayaran untuk Pembeli', style: AppText.titleMd()),
                    TextButton(
                      onPressed: () => _openEditPaymentSheet(context),
                      child: const Text('Atur Rekening'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.account_balance_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.bankAccountNumber.isEmpty
                                      ? 'Instruksi Pembayaran WA'
                                      : 'Transfer ${s.bankName} • ${s.bankAccountNumber}',
                                  style: AppText.titleMd(),
                                ),
                                if (s.bankAccountHolder.isNotEmpty)
                                  Text(
                                    'a.n. ${s.bankAccountHolder}',
                                    style: AppText.bodyMd(),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (s.paymentInstruction.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(s.paymentInstruction, style: AppText.bodyMd()),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  child: Row(
                    children: [
                      const Icon(Icons.qr_code_2, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QRIS Dinamis & Mutasi GoPay',
                              style: AppText.titleMd(),
                            ),
                            Text(
                              s.hasQris
                                  ? (s.hasGopayAuto
                                        ? 'QRIS Aktif • Cek Mutasi Otomatis Aktif'
                                        : 'QRIS Dinamis Aktif (cek manual / bukti foto)')
                                  : 'Belum diatur — transfer manual tetap aktif',
                              style: AppText.bodyMd(),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openEditQrisSheet(context),
                        child: const Text('Atur QRIS'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Riwayat Penjualan Bulanan
                Text('Riwayat Penjualan Bulanan', style: AppText.titleMd()),
                const SizedBox(height: AppSpacing.md),
                if (monthly.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.bar_chart_outlined,
                    title: 'Belum ada transaksi lunas',
                    subtitle: 'Ringkasan bulanan akan terisi otomatis.',
                  )
                else
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < monthly.length; i++) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(
                              monthly[i].key,
                              style: AppText.titleMd(),
                            ),
                            subtitle: Text(
                              '${monthly[i].value.count} order • ${formatRupiah(monthly[i].value.revenue)}',
                              style: AppText.monoMd(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.section),

                // Akun & Keamanan
                Text('Akun & Keamanan', style: AppText.titleMd()),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: Text('Ubah Password', style: AppText.labelLg()),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openChangePasswordDialog(context),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(
                          Icons.logout,
                          color: AppColors.error,
                        ),
                        title: Text(
                          'Keluar',
                          style: AppText.labelLg(color: AppColors.error),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => widget.controller.authRepo.signOut(),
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

  Future<void> _openEditProfileSheet(BuildContext context) async {
    final ownerCtrl = TextEditingController(
      text: widget.controller.profile?.ownerName ?? '',
    );
    final storeCtrl = TextEditingController(
      text: widget.controller.settings.storeName,
    );
    final phoneCtrl = TextEditingController(
      text:
          widget.controller.profile?.storePhone ??
          widget.controller.settings.waPhone,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit Profil', style: AppText.headlineMd()),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: ownerCtrl,
              decoration: const InputDecoration(labelText: 'Nama Penjual'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: storeCtrl,
              decoration: const InputDecoration(labelText: 'Nama Toko'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon Toko',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () async {
                final err = await widget.controller.updateProfile(
                  ownerName: ownerCtrl.text,
                  storeName: storeCtrl.text,
                  storePhone: phoneCtrl.text,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _snack(err ?? 'Profil penjual diperbarui.');
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditPaymentSheet(BuildContext context) async {
    final s = widget.controller.settings;
    final bankCtrl = TextEditingController(text: s.bankName);
    final accCtrl = TextEditingController(text: s.bankAccountNumber);
    final holderCtrl = TextEditingController(text: s.bankAccountHolder);
    final instrCtrl = TextEditingController(text: s.paymentInstruction);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          0,
          AppSpacing.pageMargin,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Atur Rekening Pembayaran', style: AppText.headlineMd()),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: bankCtrl,
              decoration: const InputDecoration(labelText: 'Nama Bank'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: accCtrl,
              decoration: const InputDecoration(labelText: 'Nomor Rekening'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: holderCtrl,
              decoration: const InputDecoration(labelText: 'Atas Nama'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: instrCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Pesan Instruksi Bayar (dikirim AI ke pembeli)',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () async {
                final err = await widget.controller.updateSettings({
                  'bank_name': bankCtrl.text.trim(),
                  'bank_account_number': accCtrl.text.trim(),
                  'bank_account_holder': holderCtrl.text.trim(),
                  'payment_instruction': instrCtrl.text.trim(),
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _snack(err ?? 'Pengaturan pembayaran diperbarui.');
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditQrisSheet(BuildContext context) async {
    final s = widget.controller.settings;
    final qrisCtrl = TextEditingController(text: s.staticQris);
    final phoneCtrl = TextEditingController(text: s.waPhone);
    final otpCtrl = TextEditingController();

    String? otpToken;
    var sendingOtp = false;
    var verifyingOtp = false;
    var savingQris = false;
    String? inlineStatus;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Atur QRIS Dinamis & GoPay Merchant',
                  style: AppText.headlineMd(),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Tempel string QRIS statis toko agar bot mengirim QRIS pas nominal. Login OTP GoPay Merchant opsional untuk cek mutasi otomatis.',
                  style: AppText.bodyMd(),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: qrisCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'String QRIS Statis',
                    hintText: '00020101021126...',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  onPressed: savingQris
                      ? null
                      : () async {
                          setSheetState(() => savingQris = true);
                          final err = await widget.controller.updateSettings({
                            'static_qris': qrisCtrl.text.trim(),
                          });
                          if (!ctx.mounted) return;
                          setSheetState(() => savingQris = false);
                          _snack(err ?? 'String QRIS berhasil disimpan.');
                        },
                  child: Text(savingQris ? 'Menyimpan...' : 'Simpan QRIS'),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Login OTP GoPay Merchant', style: AppText.titleMd()),
                    if (s.hasGopayAuto)
                      const StatusPill(
                        label: 'Terhubung',
                        icon: Icons.check_circle_outline,
                        tone: BadgeTone.success,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'No. HP GoPay Merchant',
                          hintText: '0812-3456-7890',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton.tonal(
                      onPressed: sendingOtp
                          ? null
                          : () async {
                              setSheetState(() {
                                sendingOtp = true;
                                inlineStatus = null;
                              });
                              try {
                                final token =
                                    await GopayMerchantService.requestOtp(
                                      phoneCtrl.text,
                                    );
                                setSheetState(() {
                                  otpToken = token;
                                  inlineStatus = 'OTP terkirim! Cek SMS/WA dari GoBiz lalu masukkan kodenya di bawah.';
                                });
                              } catch (e) {
                                setSheetState(() {
                                  inlineStatus = 'Gagal kirim OTP: $e';
                                });
                              } finally {
                                setSheetState(() => sendingOtp = false);
                              }
                            },
                      child: Text(sendingOtp ? '...' : 'Kirim OTP'),
                    ),
                  ],
                ),
                if (otpToken != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: otpCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Kode OTP GoBiz',
                            hintText: 'Masukkan OTP',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton(
                        onPressed: verifyingOtp
                            ? null
                            : () async {
                                setSheetState(() {
                                  verifyingOtp = true;
                                  inlineStatus = null;
                                });
                                try {
                                  final session =
                                      await GopayMerchantService.verifyOtp(
                                        otp: otpCtrl.text,
                                        otpToken: otpToken!,
                                      );
                                  final err = await widget.controller
                                      .updateSettings({
                                        'static_qris': qrisCtrl.text.trim(),
                                        'gopay_merchant_id': session.merchantId,
                                        'gopay_access_token':
                                            session.accessToken,
                                        'gopay_refresh_token':
                                            session.refreshToken,
                                        'gopay_token_expires_at':
                                            session.expiresAt,
                                      });
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  _snack(
                                    err ?? 'GoPay Merchant terhubung! Cek mutasi otomatis aktif.',
                                  );
                                } catch (e) {
                                  setSheetState(() {
                                    inlineStatus = 'Verifikasi gagal: $e';
                                  });
                                } finally {
                                  if (ctx.mounted) {
                                    setSheetState(() => verifyingOtp = false);
                                  }
                                }
                              },
                        child: Text(verifyingOtp ? '...' : 'Verifikasi'),
                      ),
                    ],
                  ),
                ],
                if (inlineStatus != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    inlineStatus!,
                    style: AppText.labelMd(color: AppColors.primary),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openChangePasswordDialog(BuildContext context) async {
    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Password'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password Baru',
            hintText: 'Minimal 6 karakter',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (ok == true && passCtrl.text.length >= 6) {
      try {
        await widget.controller.authRepo.updatePassword(passCtrl.text);
        _snack('Password berhasil diperbarui.');
      } catch (e) {
        _snack('Gagal mengubah password.');
      }
    }
    passCtrl.dispose();
  }
}
