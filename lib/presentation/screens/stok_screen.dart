import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/product.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';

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
          FrostHeader(storeName: widget.controller.settings.storeName),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Stok Freezer',
                            style: AppText.headlineMd(context),
                          ),
                          Text(
                            'Ketuk + atau − untuk ubah jumlah stok',
                            style: AppText.bodyMd(context),
                          ),
                        ],
                      ),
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
                const SizedBox(height: AppSpacing.lg),

                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama produk...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                SingleChildScrollView(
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
                const SizedBox(height: AppSpacing.lg),

                if (filtered.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'Produk tidak ditemukan',
                    subtitle: 'Coba ubah filter atau kata kunci pencarian.',
                  )
                else
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const Divider(),
                          _ProductStockTile(
                            product: filtered[i],
                            onTap: () =>
                                _openProductActionSheet(context, filtered[i]),
                            onDelta: (delta) async {
                              final err = await widget.controller.adjustStock(
                                filtered[i].id,
                                delta,
                              );
                              if (err != null && context.mounted) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(content: Text(err)));
                              }
                            },
                          ),
                        ],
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

  Future<void> _openAddProductSheet(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '3');
    final unitCtrl = TextEditingController(text: 'pack');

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
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tambah Menu & Stok', style: AppText.headlineMd(ctx)),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: nameCtrl,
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
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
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
                      controller: unitCtrl,
                      decoration: const InputDecoration(labelText: 'Satuan'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stok Awal'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: minCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Batas Minimum',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final err = await widget.controller.addProduct(
                    nama: nameCtrl.text,
                    harga: int.parse(priceCtrl.text),
                    availableStock: int.tryParse(stockCtrl.text) ?? 0,
                    minStock: int.tryParse(minCtrl.text) ?? 3,
                    satuan: unitCtrl.text,
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(err ?? 'Menu baru berhasil ditambahkan.'),
                    ),
                  );
                },
                child: const Text('Simpan Menu'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProductActionSheet(
    BuildContext context,
    Product product,
  ) async {
    final palette = context.palette;
    final canClear = product.availableStock > product.bookedStock;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            0,
            AppSpacing.pageMargin,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(product.nama, style: AppText.headlineMd(context)),
              const SizedBox(height: 4),
              Text(
                '${formatRupiah(product.harga)}/${product.satuan} • Stok ${product.availableStock} • Dipesan ${product.bookedStock}',
                style: AppText.monoMd(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (canClear) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final delta =
                        -(product.availableStock - product.bookedStock);
                    final err = await widget.controller.adjustStock(
                      product.id,
                      delta,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ?? 'Stok ${product.nama} dikosongkan.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.layers_clear_outlined, size: 18),
                  label: const Text('Kosongkan Stok (0)'),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.error,
                  foregroundColor: palette.onPrimary,
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _confirmDeleteProduct(context, product);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus Menu Permanen'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    Product product,
  ) async {
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Menu?'),
        content: Text(
          'Menu "${product.nama}" akan dihapus permanen dari katalog toko dan tidak ditawarkan lagi oleh Bot WA.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.error,
              foregroundColor: palette.onPrimary,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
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
