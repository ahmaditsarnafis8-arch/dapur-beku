import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/product_edit_validator.dart';
import '../../data/models/product.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/centered_dialog.dart';
import '../widgets/tab_entrance.dart';

class StokScreen extends StatefulWidget {
  const StokScreen({
    super.key,
    required this.controller,
    this.onNotificationTap,
  });

  final AppController controller;
  final VoidCallback? onNotificationTap;

  @override
  State<StokScreen> createState() => _StokScreenState();
}

class _StokScreenState extends State<StokScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'semua';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final all = widget.controller.products;
    final habisCount = all.where((p) => p.status == StockStatus.habis).length;
    final menipisCount = all
        .where((p) => p.status == StockStatus.menipis)
        .length;
    final amanCount = all.where((p) => p.status == StockStatus.aman).length;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = all.where((p) {
      final matchFilter = switch (_filter) {
        'habis' => p.status == StockStatus.habis,
        'menipis' => p.status == StockStatus.menipis,
        'aman' => p.status == StockStatus.aman,
        _ => true,
      };
      final matchQuery =
          query.isEmpty ||
          p.nama.toLowerCase().contains(query) ||
          p.aliases.any((a) => a.toLowerCase().contains(query));
      return matchFilter && matchQuery;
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text('Stok', style: AppText.headlineMd(context)),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.secondaryContainer,
                          foregroundColor: palette.onSecondaryContainer,
                        ),
                        onPressed: () => _openAddProductSheet(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Menu'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                StaggerItem(
                  index: 2,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Cari nama produk...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                StaggerItem(
                  index: 3,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'Semua (${all.length})',
                          selected: _filter == 'semua',
                          onTap: () => setState(() => _filter = 'semua'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _FilterChip(
                          label: 'Habis ($habisCount)',
                          selected: _filter == 'habis',
                          onTap: () => setState(() => _filter = 'habis'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _FilterChip(
                          label: 'Menipis ($menipisCount)',
                          selected: _filter == 'menipis',
                          onTap: () => setState(() => _filter = 'menipis'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _FilterChip(
                          label: 'Aman ($amanCount)',
                          selected: _filter == 'aman',
                          onTap: () => setState(() => _filter = 'aman'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                StaggerItem(
                  index: 4,
                  child: filtered.isEmpty
                      ? const EmptyStateCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'Produk tidak ditemukan',
                          subtitle: 'Coba ubah filter atau kata kunci pencarian.',
                        )
                      : SurfaceCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0) const Divider(),
                                _ProductStockTile(
                                  product: filtered[i],
                                  onTap: () => _openProductActionSheet(
                                    context,
                                    filtered[i],
                                  ),
                                  onDelta: (delta) async {
                                    final err = await widget.controller
                                        .adjustStock(filtered[i].id, delta);
                                    if (err != null && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(content: Text(err)),
                                          );
                                    }
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddProductSheet(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await showCenteredScaleDialog<void>(
      context: context,
      builder: (ctx) => _AddProductDialog(
        controller: widget.controller,
        messenger: messenger,
      ),
    );
  }

  Future<void> _openProductActionSheet(
    BuildContext context,
    Product product,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await showCenteredScaleDialog<void>(
      context: context,
      builder: (ctx) => _ProductActionDialog(
        product: product,
        controller: widget.controller,
        messenger: messenger,
        onRequestDelete: () => _confirmDeleteProduct(context, product),
      ),
    );
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    Product product,
  ) async {
    final palette = context.palette;
    final confirmed = await showCenteredScaleDialog<bool>(
      context: context,
      builder: (ctx) {
        final dialogPalette = ctx.palette;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            side: BorderSide(color: dialogPalette.outlineVariant),
          ),
          title: const Text('Hapus Menu?'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              'Menu "${product.nama}" akan dihapus permanen dari katalog toko dan tidak ditawarkan lagi oleh Bot WA.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.error,
                foregroundColor: palette.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    final err = await widget.controller.deleteProduct(product);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Menu "${product.nama}" berhasil dihapus.'),
      ),
    );
  }
}

enum _ProductDialogStep { actions, edit, confirmExtremePrice }

class _AddProductDialog extends StatefulWidget {
  const _AddProductDialog({
    required this.controller,
    required this.messenger,
  });

  final AppController controller;
  final ScaffoldMessengerState messenger;

  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  static const List<String> _unitOptions = [
    'pack',
    'pcs',
    'box',
    'kg',
    'bungkus',
    'porsi',
    'botol',
    'cup',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '10');
  final _minCtrl = TextEditingController(text: '3');
  final _unitCtrl = TextEditingController(text: 'pack');
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _minCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  void _selectUnit(String unit) {
    setState(() => _unitCtrl.text = unit);
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final err = await widget.controller.addProduct(
      nama: _nameCtrl.text,
      harga: int.parse(_priceCtrl.text),
      availableStock: int.tryParse(_stockCtrl.text) ?? 0,
      minStock: int.tryParse(_minCtrl.text) ?? 3,
      satuan: _unitCtrl.text,
    );
    if (!mounted) return;
    Navigator.pop(context);
    widget.messenger.showSnackBar(
      SnackBar(content: Text(err ?? 'Menu baru berhasil ditambahkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final selectedUnit = _unitCtrl.text;

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: palette.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: palette.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tambah Menu & Stok',
                          style: AppText.headlineMd(context),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        icon: Icon(
                          Icons.close_rounded,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: !_saving,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk',
                      hintText: 'Contoh: Cireng Rujak (Isi 15)',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceCtrl,
                          enabled: !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Harga (Rp)',
                            hintText: '20000',
                          ),
                          validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                              ? 'Tidak valid'
                              : null,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextFormField(
                          controller: _unitCtrl,
                          readOnly: true,
                          enabled: !_saving,
                          decoration: InputDecoration(
                            labelText: 'Satuan',
                            suffixIcon: Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Pilih satuan:',
                    style: AppText.labelSm(
                      context,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final unit in _unitOptions)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _saving ? null : () => _selectUnit(unit),
                          child: AnimatedContainer(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selectedUnit == unit
                                  ? palette.primary
                                  : palette.surfaceContainer,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selectedUnit == unit
                                    ? palette.primary
                                    : palette.outlineVariant,
                              ),
                            ),
                            child: Text(
                              unit,
                              style: AppText.labelMd(
                                context,
                                color: selectedUnit == unit
                                    ? palette.onPrimary
                                    : palette.onSurface,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stockCtrl,
                          enabled: !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Stok Awal',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextFormField(
                          controller: _minCtrl,
                          enabled: !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Batas Minimum',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.onPrimary,
                            ),
                          )
                        : const Text('Simpan Menu'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductActionDialog extends StatefulWidget {
  const _ProductActionDialog({
    required this.product,
    required this.controller,
    required this.messenger,
    required this.onRequestDelete,
  });

  final Product product;
  final AppController controller;
  final ScaffoldMessengerState messenger;
  final Future<void> Function() onRequestDelete;

  @override
  State<_ProductActionDialog> createState() => _ProductActionDialogState();
}

class _ProductActionDialogState extends State<_ProductActionDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;

  _ProductDialogStep _step = _ProductDialogStep.actions;
  bool _saving = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.product.nama);
    _priceCtrl = TextEditingController(text: '${widget.product.harga}');
    _stockCtrl = TextEditingController(
      text: '${widget.product.availableStock}',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  ProductEditValidation _validate() => ProductEditValidator.validate(
    product: widget.product,
    rawNama: _nameCtrl.text,
    rawHarga: _priceCtrl.text,
    rawStock: _stockCtrl.text,
  );

  void _enterEditMode() {
    setState(() {
      _submitError = null;
      _step = _ProductDialogStep.edit;
    });
  }

  Future<void> _onTapSave(ProductEditValidation validation) async {
    if (_saving || !validation.canSubmit) return;
    if (validation.isExtremePriceChange) {
      setState(() {
        _submitError = null;
        _step = _ProductDialogStep.confirmExtremePrice;
      });
      return;
    }
    await _performSave(validation);
  }

  Future<void> _performSave(ProductEditValidation validation) async {
    if (_saving || !validation.canSubmit) return;
    setState(() {
      _saving = true;
      _submitError = null;
    });

    final err = await widget.controller.updateProduct(
      id: widget.product.id,
      nama: validation.sanitizedNama,
      harga: validation.parsedHarga!,
      availableStock: validation.parsedStock!,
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
    widget.messenger.showSnackBar(
      SnackBar(
        content: Text('Produk "${validation.sanitizedNama}" diperbarui.'),
      ),
    );
  }

  Future<void> _clearStock() async {
    if (_saving) return;
    final p = widget.product;
    final delta = -(p.availableStock - p.bookedStock);
    Navigator.pop(context);
    final err = await widget.controller.adjustStock(p.id, delta);
    widget.messenger.showSnackBar(
      SnackBar(content: Text(err ?? 'Stok ${p.nama} dikosongkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final switchDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final switcher = AnimatedSwitcher(
      duration: switchDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      child: switch (_step) {
        _ProductDialogStep.actions => _buildActionsStep(context),
        _ProductDialogStep.edit => _buildEditStep(context),
        _ProductDialogStep.confirmExtremePrice =>
          _buildExtremePriceStep(context),
      },
    );

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: palette.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: palette.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: disableAnimations
                ? switcher
                : AnimatedSize(
                    duration: switchDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: switcher,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionsStep(BuildContext context) {
    final palette = context.palette;
    final product = widget.product;
    final canClear = product.availableStock > product.bookedStock;

    return Column(
      key: const ValueKey('actions'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(product.nama, style: AppText.headlineMd(context)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${formatRupiah(product.harga)}/${product.satuan} • Stok ${product.availableStock} • Dipesan ${product.bookedStock}',
          style: AppText.monoMd(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            backgroundColor: palette.secondaryContainer,
            foregroundColor: palette.onSecondaryContainer,
          ),
          onPressed: _enterEditMode,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Edit Produk'),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (canClear) ...[
          OutlinedButton.icon(
            onPressed: _clearStock,
            icon: const Icon(Icons.layers_clear_outlined, size: 18),
            label: const Text('Kosongkan Stok (0)'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: palette.error,
            foregroundColor: palette.onError,
          ),
          onPressed: () {
            Navigator.pop(context);
            widget.onRequestDelete();
          },
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Hapus Menu Permanen'),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }

  Widget _buildEditStep(BuildContext context) {
    final palette = context.palette;
    final product = widget.product;
    final validation = _validate();

    return Column(
      key: const ValueKey('edit'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Edit Produk', style: AppText.headlineMd(context)),
            ),
            Text(
              '${validation.sanitizedNama.length}/${ProductEditValidator.maxNameLength}',
              style: AppText.monoMd(
                context,
                size: 12,
                color: validation.namaError != null
                    ? palette.error
                    : palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _nameCtrl,
          enabled: !_saving,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _submitError = null),
          decoration: InputDecoration(
            labelText: 'Nama Produk',
            errorText: validation.namaError,
            errorMaxLines: 2,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _priceCtrl,
          enabled: !_saving,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() => _submitError = null),
          decoration: InputDecoration(
            labelText: 'Harga (Rp)',
            errorText: validation.hargaError,
            errorMaxLines: 2,
          ),
        ),
        if (validation.parsedHarga != null && validation.parsedHarga! > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pratinjau: ${formatRupiah(validation.parsedHarga!)}/${product.satuan}',
            style: AppText.monoMd(context, color: palette.secondary, size: 12),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _stockCtrl,
          enabled: !_saving,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() => _submitError = null),
          decoration: InputDecoration(
            labelText: 'Stok (${product.satuan})',
            helperText:
                'Sedang dipesan ${product.bookedStock}, stok tidak boleh lebih kecil',
            helperMaxLines: 2,
            errorText: validation.stockError,
            errorMaxLines: 2,
          ),
        ),
        if (validation.changes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _ChangesSummaryBox(changes: validation.changes),
        ],
        if (validation.isExtremePriceChange &&
            validation.extremePriceWarning != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _ExtremePriceWarningBox(message: validation.extremePriceWarning!),
        ],
        if (_submitError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _submitError!,
            style: AppText.bodyMd(context, color: palette.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _submitError = null;
                        _step = _ProductDialogStep.actions;
                      }),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: (!_saving && validation.canSubmit)
                    ? () => _onTapSave(validation)
                    : null,
                child: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.onPrimary,
                        ),
                      )
                    : const Text('Simpan'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExtremePriceStep(BuildContext context) {
    final palette = context.palette;
    final validation = _validate();

    return Column(
      key: const ValueKey('confirm_price'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Konfirmasi Perubahan Harga',
          style: AppText.headlineMd(context),
        ),
        const SizedBox(height: AppSpacing.md),
        if (validation.extremePriceWarning != null)
          _ExtremePriceWarningBox(message: validation.extremePriceWarning!),
        if (validation.changes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _ChangesSummaryBox(changes: validation.changes),
        ],
        if (_submitError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _submitError!,
            style: AppText.bodyMd(context, color: palette.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _submitError = null;
                        _step = _ProductDialogStep.edit;
                      }),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Periksa Lagi', maxLines: 1),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: (!_saving && validation.canSubmit)
                    ? () => _performSave(validation)
                    : null,
                child: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.onPrimary,
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Ya, Simpan', maxLines: 1),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChangesSummaryBox extends StatelessWidget {
  const _ChangesSummaryBox({required this.changes});

  final List<ProductEditChange> changes;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surfaceLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Perubahan',
            style: AppText.labelMd(context, color: palette.primary),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < changes.length; i++) ...[
            if (i > 0) const SizedBox(height: 2),
            Text(
              '${changes[i].fieldLabel}: ${changes[i].before} → ${changes[i].after}',
              style: AppText.bodyMd(context, color: palette.onSurface),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExtremePriceWarningBox extends StatelessWidget {
  const _ExtremePriceWarningBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: palette.onWarningContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.labelMd(
                context,
                color: palette.onWarningContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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

class _ProductStockTile extends StatelessWidget {
  const _ProductStockTile({
    required this.product,
    required this.onDelta,
    required this.onTap,
  });

  final Product product;
  final ValueChanged<int> onDelta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (label, icon, tone) = switch (product.status) {
      StockStatus.habis => ('Habis', Icons.error_outline, BadgeTone.error),
      StockStatus.menipis => (
        'Menipis',
        Icons.warning_amber_rounded,
        BadgeTone.warning,
      ),
      StockStatus.aman => (
        'Aman',
        Icons.check_circle_outline,
        BadgeTone.success,
      ),
    };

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
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${formatRupiah(product.harga)}/${product.satuan}',
                        style: AppText.monoMd(context),
                      ),
                      StatusPill(label: label, icon: icon, tone: tone),
                    ],
                  ),
                  if (product.bookedStock > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Siap jual ${product.readyStock} • Dipesan ${product.bookedStock}',
                      style: AppText.labelSm(context, color: palette.secondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepperButton(
                  icon: Icons.remove,
                  filled: false,
                  onTap: () => onDelta(-1),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    '${product.availableStock}',
                    textAlign: TextAlign.center,
                    style: AppText.monoMd(
                      context,
                      color: palette.onSurface,
                      weight: FontWeight.w700,
                      size: 15,
                    ),
                  ),
                ),
                _StepperButton(
                  icon: Icons.add,
                  filled: true,
                  onTap: () => onDelta(1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: filled ? palette.secondaryContainer : palette.surfaceLow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 18,
            color: filled ? palette.onSecondaryContainer : palette.onSurface,
          ),
        ),
      ),
    );
  }
}
