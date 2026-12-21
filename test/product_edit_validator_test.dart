import 'package:dapur_beku/core/utils/content_filter.dart';
import 'package:dapur_beku/core/utils/formatters.dart';
import 'package:dapur_beku/core/utils/product_edit_validator.dart';
import 'package:dapur_beku/data/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

Product _sampleProduct({
  String nama = 'Dimsum Ayam',
  int harga = 20000,
  int availableStock = 10,
  int bookedStock = 3,
}) {
  return Product(
    id: 'prod_dimsum_1',
    nama: nama,
    aliases: const ['dimsum'],
    harga: harga,
    availableStock: availableStock,
    bookedStock: bookedStock,
    minStock: 3,
    satuan: 'pack',
    updatedAt: DateTime(2026, 12, 20),
  );
}

void main() {
  group('ProductEditValidator', () {
    test('tidak ada perubahan -> valid tapi canSubmit false', () {
      final p = _sampleProduct();
      final res = ProductEditValidator.validate(
        product: p,
        rawNama: 'Dimsum Ayam',
        rawHarga: '20000',
        rawStock: '10',
      );
      expect(res.isValid, isTrue);
      expect(res.hasChanges, isFalse);
      expect(res.canSubmit, isFalse);
      expect(res.changes, isEmpty);
      expect(res.isExtremePriceChange, isFalse);
    });

    test('spasi tepi di-trim sehingga nilai sama dianggap tidak berubah', () {
      final p = _sampleProduct();
      final res = ProductEditValidator.validate(
        product: p,
        rawNama: '  Dimsum Ayam  ',
        rawHarga: ' 20000 ',
        rawStock: ' 10 ',
      );
      expect(res.sanitizedNama, 'Dimsum Ayam');
      expect(res.hasChanges, isFalse);
      expect(res.canSubmit, isFalse);
    });

    test('nama kosong, > 80 karakter, atau kata terlarang ditolak', () {
      final p = _sampleProduct();

      final empty = ProductEditValidator.validate(
        product: p,
        rawNama: '   ',
        rawHarga: '20000',
        rawStock: '10',
      );
      expect(empty.namaError, isNotNull);
      expect(empty.canSubmit, isFalse);

      final tooLong = ProductEditValidator.validate(
        product: p,
        rawNama: 'A' * 81,
        rawHarga: '20000',
        rawStock: '10',
      );
      expect(tooLong.namaError, isNotNull);
      expect(tooLong.canSubmit, isFalse);

      final exact80 = ProductEditValidator.validate(
        product: p,
        rawNama: 'A' * 80,
        rawHarga: '20000',
        rawStock: '10',
      );
      expect(exact80.namaError, isNull);
      expect(exact80.canSubmit, isTrue);

      final blocked = ProductEditValidator.validate(
        product: p,
        rawNama: 'Dimsum anjing',
        rawHarga: '20000',
        rawStock: '10',
      );
      expect(blocked.namaError, ContentFilter.blockedErrorMessage);
      expect(blocked.canSubmit, isFalse);
    });

    test('harga harus > 0 dan validasi batas atas', () {
      final p = _sampleProduct();

      final zero = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '0',
        rawStock: '10',
      );
      expect(zero.hargaError, isNotNull);
      expect(zero.canSubmit, isFalse);

      final empty = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '',
        rawStock: '10',
      );
      expect(empty.hargaError, isNotNull);

      final tooHigh = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '1000000000',
        rawStock: '10',
      );
      expect(tooHigh.hargaError, isNotNull);
    });

    test('stok harus >= bookedStock dan <= 999999', () {
      final p = _sampleProduct(availableStock: 10, bookedStock: 4);

      final belowBooked = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '20000',
        rawStock: '3',
      );
      expect(belowBooked.stockError, isNotNull);
      expect(belowBooked.canSubmit, isFalse);

      final equalBooked = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '20000',
        rawStock: '4',
      );
      expect(equalBooked.stockError, isNull);
      expect(equalBooked.canSubmit, isTrue);

      final overMax = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '20000',
        rawStock: '1000000',
      );
      expect(overMax.stockError, isNotNull);
      expect(overMax.canSubmit, isFalse);
    });

    test('ringkasan perubahan hanya memuat field yang berubah', () {
      final p = _sampleProduct(
        nama: 'Dimsum Ayam',
        harga: 20000,
        availableStock: 10,
      );
      final res = ProductEditValidator.validate(
        product: p,
        rawNama: 'Dimsum Udang',
        rawHarga: '20000',
        rawStock: '15',
      );
      expect(res.canSubmit, isTrue);
      expect(res.changes, hasLength(2));
      expect(res.changes[0].fieldLabel, 'Nama');
      expect(res.changes[0].before, 'Dimsum Ayam');
      expect(res.changes[0].after, 'Dimsum Udang');
      expect(res.changes[1].fieldLabel, 'Stok');
      expect(res.changes[1].before, '10 pack');
      expect(res.changes[1].after, '15 pack');
      expect(res.isExtremePriceChange, isFalse);
    });

    test('deteksi perubahan harga ekstrem >= 2x atau <= 0.5x', () {
      final p = _sampleProduct(harga: 20000);

      final doublePrice = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '40000',
        rawStock: '10',
      );
      expect(doublePrice.isExtremePriceChange, isTrue);
      expect(doublePrice.extremePriceWarning, contains(formatRupiah(40000)));

      final justBelowDouble = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '39999',
        rawStock: '10',
      );
      expect(justBelowDouble.isExtremePriceChange, isFalse);

      final halfPrice = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '10000',
        rawStock: '10',
      );
      expect(halfPrice.isExtremePriceChange, isTrue);
      expect(halfPrice.extremePriceWarning, contains(formatRupiah(10000)));

      final justAboveHalf = ProductEditValidator.validate(
        product: p,
        rawNama: p.nama,
        rawHarga: '10001',
        rawStock: '10',
      );
      expect(justAboveHalf.isExtremePriceChange, isFalse);
    });
  });
}
