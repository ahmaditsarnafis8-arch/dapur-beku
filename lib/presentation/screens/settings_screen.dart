import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/report_exporter.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/content_filter.dart';
import '../../core/utils/error_message.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/sales_report.dart';
import '../../core/utils/sales_report_xlsx.dart';
import '../../state/app_controller.dart';
import '../../state/theme_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/tab_entrance.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.themeController,
    this.onNotificationTap,
    this.reportExporter = exportSalesReportXlsx,
  });

  final AppController controller;
  final ThemeController themeController;
  final VoidCallback? onNotificationTap;
  final SalesReportExporter reportExporter;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _waPhoneCtrl = TextEditingController();
  final _personaCtrl = TextEditingController();
  bool _requestingCode = false;
  bool _savingPersona = false;
  bool _signingOut = false;
  String? _exportingReportKey;
  String? _personaError;

  static const _aiModes = ['Otomatis', 'Draft Dulu', 'Pantau Saja'];

  @override
  void initState() {
    super.initState();
    _waPhoneCtrl.text = widget.controller.settings.waPhone;
    _personaCtrl.text = widget.controller.settings.aiPersona;
    _personaCtrl.addListener(_onPersonaChanged);
  }

  void _onPersonaChanged() {
    if (!mounted) return;
    setState(() {
      if (_personaError != null) _personaError = null;
    });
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
    _personaCtrl.removeListener(_onPersonaChanged);
    _waPhoneCtrl.dispose();
    _personaCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _exportSalesReport(
    BuildContext originContext, {
    YearMonthKey? period,
    String exportKey = '__all__',
  }) async {
    if (_exportingReportKey != null) return;

    Rect? originRect;
    final renderObject = originContext.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final offset = renderObject.localToGlobal(Offset.zero);
      originRect = offset & renderObject.size;
    }

    setState(() => _exportingReportKey = exportKey);
    try {
      await Future<void>.delayed(Duration.zero);
      final report = SalesReportBuilder.build(
        storeName: widget.controller.settings.storeName,
        orders: widget.controller.orders,
        period: period,
      );
      final bytes = SalesReportXlsxWriter.encode(report);
      final outcome = await widget.reportExporter(
        bytes: bytes,
        fileName: report.fileName,
        sharePositionOrigin: originRect,
      );
      if (!mounted) return;
      _snack(
        outcome == ReportExportOutcome.cancelled
            ? 'Pengunduhan laporan dibatalkan.'
            : 'Laporan ${report.fileName} berhasil disiapkan.',
      );
    } catch (_) {
      _snack('Gagal menyiapkan laporan penjualan.');
    } finally {
      if (mounted) {
        setState(() => _exportingReportKey = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = widget.controller.settings;
    final p = widget.controller.profile;
    final ownerName = p?.ownerName?.trim() ?? '';
    final ownerDisplay = ownerName.isNotEmpty
        ? '$ownerName • Pemilik'
        : 'Pemilik Toko';
    final storeDisplay = s.storeName.trim();
    final emailDisplay = p?.email ?? '';
    final profileSubtitle = [
      if (storeDisplay.isNotEmpty) storeDisplay,
      if (emailDisplay.isNotEmpty) emailDisplay,
    ].join(' • ');
    final buckets = widget.controller.monthlySalesBuckets;

    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
        children: [
          StaggerItem(index: 0, child: FrostHeader(storeName: s.storeName)),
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Settings', style: AppText.headlineMd(context)),
                      const SizedBox(height: AppSpacing.md),

                      // Profil Penjual
                      SurfaceCard(
                        child: Row(
                          children: [
                            ExcludeSemantics(
                              child: CircleAvatar(
                                radius: 24,
                                backgroundColor: palette.secondaryContainer,
                                child: Icon(
                                  Icons.storefront_rounded,
                                  size: 26,
                                  color: palette.onSecondaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ownerDisplay,
                                    style: AppText.titleMd(context),
                                  ),
                                  Text(
                                    profileSubtitle,
                                    style: AppText.bodyMd(context),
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
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Bot WhatsApp Penjual (Pairing Code Real-Time)
                StaggerItem(
                  index: 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Bot WhatsApp Penjual',
                        style: AppText.titleMd(context),
                      ),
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
                ),
                const SizedBox(height: AppSpacing.md),
                StaggerItem(
                  index: 3,
                  child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: palette.secondaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Icon(
                              Icons.smart_toy_outlined,
                              color: palette.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'FrostBot WA Seller',
                                  style: AppText.titleMd(context),
                                ),
                                Text(
                                  s.waPhone.isEmpty
                                      ? 'Belum ada nomor tertaut'
                                      : displayWaPhone(s.waPhone),
                                  style: AppText.monoMd(context),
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
                      Text(
                        'Tautkan Nomor Bot WA',
                        style: AppText.labelLg(context),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Masukkan nomor WhatsApp untuk mendapatkan kode tautan 8 digit dari server bot.',
                        style: AppText.bodyMd(context),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: TextField(
                                    controller: _waPhoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      hintText: '0812-3456-7890',
                                      prefixIcon: Icon(Icons.phone_outlined),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.4,
                                ),
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    textStyle: AppText.labelLg(context),
                                  ),
                                  onPressed: _requestingCode
                                      ? null
                                      : () async {
                                          setState(
                                            () => _requestingCode = true,
                                          );
                                          final err = await widget.controller
                                              .requestWaPairing(
                                                _waPhoneCtrl.text,
                                              );
                                          if (mounted) {
                                            setState(
                                              () => _requestingCode = false,
                                            );
                                            _snack(
                                              err ??
                                                  'Meminta kode pairing ke server bot...',
                                            );
                                          }
                                        },
                                  icon: _requestingCode
                                      ? SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.onSurfaceVariant,
                                          ),
                                        )
                                      : const Icon(Icons.qr_code, size: 16),
                                  label: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('Minta Kode', maxLines: 1),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      if (s.waPairingCode.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: palette.secondaryContainer,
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
                                      context,
                                      color: palette.primary,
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
                                  context,
                                  color: palette.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Tampilan
                StaggerItem(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Tampilan', style: AppText.titleMd(context)),
                      const SizedBox(height: AppSpacing.md),
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Tema Aplikasi',
                              style: AppText.labelLg(context),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Pilih tampilan terang, gelap, atau ikuti pengaturan perangkat.',
                              style: AppText.bodyMd(context),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ListenableBuilder(
                              listenable: widget.themeController,
                              builder: (context, _) {
                                return SegmentedButton<ThemeMode>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.system,
                                      icon: Icon(
                                        Icons.brightness_auto,
                                        size: 18,
                                      ),
                                      label: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text('Sistem', maxLines: 1),
                                      ),
                                    ),
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.light,
                                      icon: Icon(Icons.light_mode, size: 18),
                                      label: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text('Terang', maxLines: 1),
                                      ),
                                    ),
                                    ButtonSegment<ThemeMode>(
                                      value: ThemeMode.dark,
                                      icon: Icon(Icons.dark_mode, size: 18),
                                      label: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text('Gelap', maxLines: 1),
                                      ),
                                    ),
                                  ],
                                  selected: {widget.themeController.mode},
                                  onSelectionChanged: (selection) {
                                    if (selection.isNotEmpty) {
                                      widget.themeController.setMode(
                                        selection.first,
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Preferensi Agent AI
                StaggerItem(
                  index: 5,
                  child: Text(
                    'Preferensi Agent AI',
                    style: AppText.titleMd(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Gaya Bahasa Bot', style: AppText.labelLg(context)),
                      const SizedBox(height: 4),
                      Text(
                        'Tulis gaya bahasa yang kamu inginkan. Perubahan langsung berlaku di chat WA berikutnya.',
                        style: AppText.bodyMd(context),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _personaCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText:
                              'Contoh: Ramah, santai, panggil Kak/Bunda, pakai sedikit emoji, jawab singkat.',
                          errorText: _personaError,
                          errorMaxLines: 2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(
                            builder: (_) {
                              final len = ContentFilter.sanitizeText(
                                _personaCtrl.text,
                              ).length;
                              final overLimit =
                                  len > ContentFilter.maxPersonaLength;
                              return Text(
                                '$len/${ContentFilter.maxPersonaLength}',
                                style: AppText.monoMd(
                                  context,
                                  size: 12,
                                  color: overLimit
                                      ? palette.error
                                      : palette.onSurfaceVariant,
                                ),
                              );
                            },
                          ),
                          FilledButton.icon(
                            onPressed: _savingPersona
                                ? null
                                : () async {
                                    final validationError =
                                        ContentFilter.validateAiPersona(
                                          _personaCtrl.text,
                                        );
                                    if (validationError != null) {
                                      setState(
                                        () => _personaError = validationError,
                                      );
                                      return;
                                    }

                                    setState(() {
                                      _personaError = null;
                                      _savingPersona = true;
                                    });
                                    final err = await widget.controller
                                        .updateAiPersona(_personaCtrl.text);
                                    if (!mounted) return;
                                    setState(() {
                                      _savingPersona = false;
                                      if (err != null) {
                                        _personaError = err;
                                      } else {
                                        _personaCtrl.text =
                                            ContentFilter.sanitizeText(
                                              _personaCtrl.text,
                                            );
                                      }
                                    });
                                    if (err == null) {
                                      _snack('Gaya bahasa bot diperbarui.');
                                    }
                                  },
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('Simpan Gaya Bahasa'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Mode Respon Bot ke Pembeli',
                        style: AppText.labelLg(context),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        emptySelectionAllowed: true,
                        style: const ButtonStyle(
                          minimumSize: WidgetStatePropertyAll(Size(0, 44)),
                          padding: WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 8),
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        segments: [
                          for (final mode in _aiModes)
                            ButtonSegment<String>(
                              value: mode,
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(mode, maxLines: 1),
                              ),
                            ),
                        ],
                        selected: _aiModes.contains(s.aiMode)
                            ? {s.aiMode}
                            : const <String>{},
                        onSelectionChanged: (selection) async {
                          if (selection.isEmpty) return;
                          final mode = selection.first;
                          if (mode == s.aiMode) return;
                          final err = await widget.controller.updateSettings({
                            'ai_mode': mode,
                          });
                          if (err != null) _snack(err);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Alert Stok Berlebih & Habis',
                          style: AppText.labelLg(context),
                        ),
                        subtitle: Text(
                          'Tampilkan saran AI di tombol AssistiveTouch',
                          style: AppText.bodyMd(context),
                        ),
                        value: s.stockAlertEnabled,
                        onChanged: (v) async {
                          final err = await widget.controller.updateSettings({
                            'stock_alert_enabled': v,
                          });
                          if (err != null) _snack(err);
                        },
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Deteksi Over-Orderan',
                          style: AppText.labelLg(context),
                        ),
                        subtitle: Text(
                          'Batas antrean harian: ${s.dailyOrderLimit} order aktif',
                          style: AppText.bodyMd(context),
                        ),
                        value: s.overOrderAlertEnabled,
                        onChanged: (v) async {
                          final err = await widget.controller.updateSettings({
                            'over_order_alert_enabled': v,
                          });
                          if (err != null) _snack(err);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.section),

                // Pembayaran untuk Pembeli
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pembayaran untuk Pembeli',
                      style: AppText.titleMd(context),
                    ),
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
                          Icon(
                            Icons.account_balance_outlined,
                            color: palette.primary,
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
                                  style: AppText.titleMd(context),
                                ),
                                if (s.bankAccountHolder.isNotEmpty)
                                  Text(
                                    'a.n. ${s.bankAccountHolder}',
                                    style: AppText.bodyMd(context),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (s.paymentInstruction.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          s.paymentInstruction,
                          style: AppText.bodyMd(context),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Metode Pembayaran',
                        style: AppText.labelLg(context),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Terima Cash',
                          style: AppText.labelLg(context),
                        ),
                        subtitle: Text(
                          'Order cash langsung diterima dan dibayar saat serah terima',
                          style: AppText.bodyMd(context),
                        ),
                        value: s.acceptCash,
                        onChanged: (v) async {
                          if (!v && !s.acceptTransfer) {
                            _snack('Minimal satu metode pembayaran harus aktif.');
                            return;
                          }
                          final err = await widget.controller
                              .updatePaymentMethods(acceptCash: v);
                          if (err != null) _snack(err);
                        },
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Terima Transfer',
                          style: AppText.labelLg(context),
                        ),
                        subtitle: Text(
                          'Pembeli mengirim bukti transfer atau QRIS via WA',
                          style: AppText.bodyMd(context),
                        ),
                        value: s.acceptTransfer,
                        onChanged: (v) async {
                          if (!v && !s.acceptCash) {
                            _snack('Minimal satu metode pembayaran harus aktif.');
                            return;
                          }
                          final err = await widget.controller
                              .updatePaymentMethods(acceptTransfer: v);
                          if (err != null) _snack(err);
                        },
                      ),
                      if (s.acceptTransfer)
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Setujui otomatis jika nominal cocok',
                            style: AppText.labelLg(context),
                          ),
                          subtitle: Text(
                            'Order transfer langsung lunas bila nominal bukti sama persis',
                            style: AppText.bodyMd(context),
                          ),
                          value: s.transferAutoApprove,
                          onChanged: (v) async {
                            final err = await widget.controller
                                .updatePaymentMethods(transferAutoApprove: v);
                            if (err != null) _snack(err);
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  child: Row(
                    children: [
                      Icon(Icons.qr_code_2, color: palette.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QRIS Dinamis & Mutasi ShopeePay',
                              style: AppText.titleMd(context),
                            ),
                            Text(
                              s.hasQris
                                  ? (s.hasShopeePayAuto
                                        ? 'QRIS Aktif • Cek Mutasi ShopeePay Aktif'
                                        : 'QRIS Dinamis Aktif (cek via bukti foto)')
                                  : 'Belum diatur. Transfer manual tetap aktif',
                              style: AppText.bodyMd(context),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Riwayat Penjualan Bulanan',
                        style: AppText.titleMd(context),
                      ),
                    ),
                    Builder(
                      builder: (btnCtx) {
                        final isExportingAll =
                            _exportingReportKey == '__all__';
                        return TextButton(
                          onPressed:
                              (buckets.isEmpty || _exportingReportKey != null)
                              ? null
                              : () => _exportSalesReport(btnCtx),
                          child: isExportingAll
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: palette.primary,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    const Text('Menyiapkan...'),
                                  ],
                                )
                              : const Text('Unduh Semua'),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (buckets.isEmpty)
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
                        for (var i = 0; i < buckets.length; i++) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(
                              buckets[i].monthLabel,
                              style: AppText.titleMd(context),
                            ),
                            subtitle: Text(
                              '${buckets[i].orderCount} order • ${formatRupiah(buckets[i].totalRevenue)}',
                              style: AppText.monoMd(context),
                            ),
                            trailing: Builder(
                              builder: (iconCtx) {
                                final bucket = buckets[i];
                                final isExportingThis =
                                    _exportingReportKey ==
                                    bucket.filePeriodSlug;
                                return IconButton(
                                  tooltip: 'Unduh laporan ${bucket.monthLabel}',
                                  onPressed: _exportingReportKey != null
                                      ? null
                                      : () => _exportSalesReport(
                                          iconCtx,
                                          period: bucket.key,
                                          exportKey: bucket.filePeriodSlug,
                                        ),
                                  icon: isExportingThis
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.primary,
                                          ),
                                        )
                                      : const Icon(Icons.download_outlined),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.section),

                // Akun & Keamanan
                Text('Akun & Keamanan', style: AppText.titleMd(context)),
                const SizedBox(height: AppSpacing.md),
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: Text(
                          'Ubah Password',
                          style: AppText.labelLg(context),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openChangePasswordDialog(context),
                      ),
                      const Divider(),
                      ListTile(
                        leading: Icon(Icons.logout, color: palette.error),
                        title: Text(
                          'Keluar',
                          style: AppText.labelLg(
                            context,
                            color: palette.error,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _signingOut
                            ? null
                            : () => _confirmAndSignOut(context),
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _EditProfileSheet(
        controller: widget.controller,
        onSaved: (msg) => _snack(msg),
      ),
    );
  }

  Future<void> _openEditPaymentSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _EditPaymentSheet(
        controller: widget.controller,
        onSaved: (msg) => _snack(msg),
      ),
    );
  }

  Future<void> _openEditQrisSheet(BuildContext context) async {
    final s = widget.controller.settings;
    final qrisCtrl = TextEditingController(text: s.staticQris);
    final tokenCtrl = TextEditingController(text: s.shopeepayToken);
    final storeIdCtrl = TextEditingController(text: s.shopeepayStoreId);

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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Atur QRIS Dinamis & Mutasi ShopeePay',
                style: AppText.headlineMd(ctx),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tempel string QRIS statis dari bank atau e-wallet mana pun (BCA, BRI, Dana, GoPay, ShopeePay, dll.) agar bot mengirim QRIS pas nominal.',
                style: AppText.bodyMd(ctx),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: qrisCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'String QRIS Statis (Semua Bank / E-Wallet)',
                  hintText: '00020101021126...',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Auto Cek Mutasi ShopeePay',
                    style: AppText.titleMd(ctx),
                  ),
                  if (s.hasShopeePayAuto)
                    const StatusPill(
                      label: 'Aktif',
                      icon: Icons.check_circle_outline,
                      tone: BadgeTone.success,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Opsional. Kosongkan jika pakai QRIS bank lain atau verifikasi via foto bukti bayar.',
                style: AppText.bodyMd(ctx),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: tokenCtrl,
                decoration: const InputDecoration(
                  labelText: 'Token ShopeePay Merchant (Opsional)',
                  hintText: 'B:...',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: storeIdCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText:
                      'Store ID ShopeePay (Opsional, otomatis jika kosong)',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  final token = tokenCtrl.text.trim();
                  if (token.isNotEmpty && !token.startsWith('B:')) {
                    _snack('Format Token ShopeePay harus diawali "B:".');
                    return;
                  }
                  final err = await widget.controller.updateSettings({
                    'static_qris': qrisCtrl.text.trim(),
                    'shopeepay_token': token,
                    'shopeepay_store_id': storeIdCtrl.text.trim(),
                  });
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _snack(err ?? 'Pengaturan QRIS berhasil disimpan.');
                },
                child: const Text('Simpan Pengaturan QRIS'),
              ),
            ],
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

  Future<void> _confirmAndSignOut(BuildContext context) async {
    if (_signingOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          icon: Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.logout_rounded, color: p.onErrorContainer),
            ),
          ),
          title: const Text(
            'Yakin mau keluar dari Dapur Beku?',
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'Kamu akan keluar dari akun penjual di perangkat ini. Data toko '
            'dan pesananmu tetap aman, tapi notifikasi order di perangkat ini '
            'berhenti sampai kamu masuk lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.error,
                foregroundColor: p.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, Keluar'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await widget.controller.authRepo.signOut();
    } catch (e) {
      if (mounted) _snack(friendlyError(e));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.controller, required this.onSaved});

  final AppController controller;
  final ValueChanged<String> onSaved;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _storeCtrl;
  late final TextEditingController _phoneCtrl;
  String? _storeError;
  String? _submitError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ownerCtrl = TextEditingController(
      text: widget.controller.profile?.ownerName ?? '',
    );
    _storeCtrl = TextEditingController(
      text: widget.controller.settings.storeName,
    );
    _phoneCtrl = TextEditingController(
      text:
          widget.controller.profile?.storePhone ??
          widget.controller.settings.waPhone,
    );
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _storeCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final storeErr = ContentFilter.validateCustomerFacingText(_storeCtrl.text);
    if (storeErr != null) {
      setState(() {
        _storeError = storeErr;
        _submitError = null;
      });
      return;
    }

    setState(() {
      _storeError = null;
      _submitError = null;
      _saving = true;
    });
    final err = await widget.controller.updateProfile(
      ownerName: _ownerCtrl.text,
      storeName: _storeCtrl.text,
      storePhone: _phoneCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _submitError = err;
      });
      return;
    }
    Navigator.pop(context);
    widget.onSaved('Profil penjual diperbarui.');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit Profil', style: AppText.headlineMd(context)),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _ownerCtrl,
              decoration: const InputDecoration(labelText: 'Nama Penjual'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _storeCtrl,
              onChanged: (_) {
                if (_storeError != null) setState(() => _storeError = null);
              },
              decoration: InputDecoration(
                labelText: 'Nama Toko',
                errorText: _storeError,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon Toko',
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _submitError!,
                style: AppText.bodyMd(context, color: palette.error),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditPaymentSheet extends StatefulWidget {
  const _EditPaymentSheet({required this.controller, required this.onSaved});

  final AppController controller;
  final ValueChanged<String> onSaved;

  @override
  State<_EditPaymentSheet> createState() => _EditPaymentSheetState();
}

class _EditPaymentSheetState extends State<_EditPaymentSheet> {
  late final TextEditingController _bankCtrl;
  late final TextEditingController _accCtrl;
  late final TextEditingController _holderCtrl;
  late final TextEditingController _instrCtrl;
  String? _instrError;
  String? _submitError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _bankCtrl = TextEditingController(text: s.bankName);
    _accCtrl = TextEditingController(text: s.bankAccountNumber);
    _holderCtrl = TextEditingController(text: s.bankAccountHolder);
    _instrCtrl = TextEditingController(text: s.paymentInstruction);
  }

  @override
  void dispose() {
    _bankCtrl.dispose();
    _accCtrl.dispose();
    _holderCtrl.dispose();
    _instrCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final instrErr = ContentFilter.validateCustomerFacingText(_instrCtrl.text);
    if (instrErr != null) {
      setState(() {
        _instrError = instrErr;
        _submitError = null;
      });
      return;
    }

    setState(() {
      _instrError = null;
      _submitError = null;
      _saving = true;
    });
    final err = await widget.controller.updatePaymentSettings(
      bankName: _bankCtrl.text,
      bankAccountNumber: _accCtrl.text,
      bankAccountHolder: _holderCtrl.text,
      paymentInstruction: _instrCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _submitError = err;
      });
      return;
    }
    Navigator.pop(context);
    widget.onSaved('Pengaturan pembayaran diperbarui.');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Atur Rekening Pembayaran',
              style: AppText.headlineMd(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _bankCtrl,
              decoration: const InputDecoration(labelText: 'Nama Bank'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _accCtrl,
              decoration: const InputDecoration(labelText: 'Nomor Rekening'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _holderCtrl,
              decoration: const InputDecoration(labelText: 'Atas Nama'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _instrCtrl,
              maxLines: 3,
              onChanged: (_) {
                if (_instrError != null) setState(() => _instrError = null);
              },
              decoration: InputDecoration(
                labelText: 'Pesan Instruksi Bayar (dikirim AI ke pembeli)',
                errorText: _instrError,
                errorMaxLines: 2,
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _submitError!,
                style: AppText.bodyMd(context, color: palette.error),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
