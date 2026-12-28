import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import 'sales_report.dart';

/// Penulis file `.xlsx` untuk `SalesReportData` dengan formatting profesional
/// (header tebal berwarna, freeze pane, lebar kolom otomatis, format Rp, dan
/// formula `SUM` asli pada baris total).
abstract final class SalesReportXlsxWriter {
  static const String _summarySheet = 'Ringkasan';
  static const String _ordersSheet = 'Rincian Pesanan';
  static const String _productsSheet = 'Per Produk';

  static final DateFormat _dateTimeFmt = DateFormat('dd/MM/yyyy HH:mm');
  static final NumFormat _intFormat = NumFormat.custom(formatCode: '#,##0');
  static final NumFormat _rupiahFormat = NumFormat.custom(
    formatCode: '"Rp."#,##0',
  );

  static final ExcelColor _navyHex = ExcelColor.fromHexString('FF0F3D6E');
  static final ExcelColor _tintHex = ExcelColor.fromHexString('FFE5F2FF');
  static final ExcelColor _altRowHex = ExcelColor.fromHexString('FFF8FAFC');
  static final ExcelColor _borderHex = ExcelColor.fromHexString('FFC3C6D0');

  static Border _thinBorder() =>
      Border(borderStyle: BorderStyle.Thin, borderColorHex: _borderHex);

  static Uint8List encode(SalesReportData report) {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', _summarySheet);

    final headerStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontFamily: 'Arial',
      fontColorHex: ExcelColor.white,
      backgroundColorHex: _navyHex,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Left,
      topBorder: _thinBorder(),
      bottomBorder: _thinBorder(),
      leftBorder: _thinBorder(),
      rightBorder: _thinBorder(),
    );

    final headerNumStyle = headerStyle.copyWith(
      horizontalAlignVal: HorizontalAlign.Right,
    );

    final metaLabelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontFamily: 'Arial',
      backgroundColorHex: _altRowHex,
      verticalAlign: VerticalAlign.Center,
    );

    final metaValueStyle = CellStyle(
      fontSize: 10,
      fontFamily: 'Arial',
      verticalAlign: VerticalAlign.Center,
    );

    final textStyle = CellStyle(
      fontSize: 10,
      fontFamily: 'Arial',
      verticalAlign: VerticalAlign.Center,
      bottomBorder: _thinBorder(),
    );

    final intStyle = CellStyle(
      fontSize: 10,
      fontFamily: 'Arial',
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      numberFormat: _intFormat,
      bottomBorder: _thinBorder(),
    );

    final rupiahStyle = CellStyle(
      fontSize: 10,
      fontFamily: 'Arial',
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      numberFormat: _rupiahFormat,
      bottomBorder: _thinBorder(),
    );

    final totalLabelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontFamily: 'Arial',
      backgroundColorHex: _tintHex,
      verticalAlign: VerticalAlign.Center,
      topBorder: _thinBorder(),
      bottomBorder: _thinBorder(),
    );

    final totalIntStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontFamily: 'Arial',
      backgroundColorHex: _tintHex,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      numberFormat: _intFormat,
      topBorder: _thinBorder(),
      bottomBorder: _thinBorder(),
    );

    final totalRupiahStyle = CellStyle(
      bold: true,
      fontSize: 10,
      fontFamily: 'Arial',
      backgroundColorHex: _tintHex,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      numberFormat: _rupiahFormat,
      topBorder: _thinBorder(),
      bottomBorder: _thinBorder(),
    );

    _writeSummarySheet(
      excel[_summarySheet],
      report: report,
      headerStyle: headerStyle,
      headerNumStyle: headerNumStyle,
      metaLabelStyle: metaLabelStyle,
      metaValueStyle: metaValueStyle,
      textStyle: textStyle,
      intStyle: intStyle,
      rupiahStyle: rupiahStyle,
      totalLabelStyle: totalLabelStyle,
      totalIntStyle: totalIntStyle,
      totalRupiahStyle: totalRupiahStyle,
    );

    _writeOrdersSheet(
      excel[_ordersSheet],
      report: report,
      headerStyle: headerStyle,
      headerNumStyle: headerNumStyle,
      textStyle: textStyle,
      rupiahStyle: rupiahStyle,
      totalLabelStyle: totalLabelStyle,
      totalRupiahStyle: totalRupiahStyle,
    );

    _writeProductsSheet(
      excel[_productsSheet],
      report: report,
      headerStyle: headerStyle,
      headerNumStyle: headerNumStyle,
      textStyle: textStyle,
      intStyle: intStyle,
      rupiahStyle: rupiahStyle,
      totalLabelStyle: totalLabelStyle,
      totalIntStyle: totalIntStyle,
      totalRupiahStyle: totalRupiahStyle,
    );

    excel.setDefaultSheet(_summarySheet);

    final rawBytes = excel.encode();
    if (rawBytes == null) {
      throw StateError('Gagal membuat data workbook Excel.');
    }

    return _postProcessOpenXml(
      Uint8List.fromList(rawBytes),
      freezeRowsBySheet: const {
        _summarySheet: 6,
        _ordersSheet: 1,
        _productsSheet: 1,
      },
    );
  }

  static void _writeSummarySheet(
    Sheet sheet, {
    required SalesReportData report,
    required CellStyle headerStyle,
    required CellStyle headerNumStyle,
    required CellStyle metaLabelStyle,
    required CellStyle metaValueStyle,
    required CellStyle textStyle,
    required CellStyle intStyle,
    required CellStyle rupiahStyle,
    required CellStyle totalLabelStyle,
    required CellStyle totalIntStyle,
    required CellStyle totalRupiahStyle,
  }) {
    final widths = <int, int>{};

    void putText(int col, int row, String value, CellStyle style) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        ..value = TextCellValue(value)
        ..cellStyle = style;
      widths[col] = math.max(widths[col] ?? 10, value.length + 4);
    }

    void putInt(int col, int row, int value, CellStyle style) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        ..value = IntCellValue(value)
        ..cellStyle = style;
      widths[col] = math.max(widths[col] ?? 12, value.toString().length + 8);
    }

    void putFormula(int col, int row, String formula, CellStyle style) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        ..value = FormulaCellValue(formula)
        ..cellStyle = style;
    }

    final titleStyle = headerStyle.copyWith(fontSizeVal: 12);
    putText(0, 0, 'Laporan Penjualan — ${report.storeName}', titleStyle);
    for (var c = 1; c <= 6; c++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0))
        ..value = TextCellValue('')
        ..cellStyle = titleStyle;
    }
    sheet.setRowHeight(0, 26);

    putText(0, 1, 'Nama Toko', metaLabelStyle);
    putText(1, 1, report.storeName, metaValueStyle);
    putText(0, 2, 'Periode', metaLabelStyle);
    putText(1, 2, report.periodLabel, metaValueStyle);
    putText(0, 3, 'Tanggal Dibuat', metaLabelStyle);
    putText(1, 3, _dateTimeFmt.format(report.generatedAt), metaValueStyle);

    const headerRow = 5;
    sheet.setRowHeight(headerRow, 24);
    const headers = <({String label, bool isNumeric})>[
      (label: 'Periode', isNumeric: false),
      (label: 'Total Pesanan', isNumeric: true),
      (label: 'Pesanan Tunai', isNumeric: true),
      (label: 'Pendapatan Tunai', isNumeric: true),
      (label: 'Pesanan Transfer', isNumeric: true),
      (label: 'Pendapatan Transfer', isNumeric: true),
      (label: 'Total Pendapatan', isNumeric: true),
    ];
    for (var c = 0; c < headers.length; c++) {
      putText(
        c,
        headerRow,
        headers[c].label,
        headers[c].isNumeric ? headerNumStyle : headerStyle,
      );
    }

    const dataStartRow = headerRow + 1; // index 6 -> Excel row 7
    final rows = report.monthlyRows;
    for (var i = 0; i < rows.length; i++) {
      final r = dataStartRow + i;
      final bucket = rows[i];
      putText(0, r, bucket.monthLabel, textStyle);
      putInt(1, r, bucket.orderCount, intStyle);
      putInt(2, r, bucket.cashCount, intStyle);
      putInt(3, r, bucket.cashRevenue, rupiahStyle);
      putInt(4, r, bucket.transferCount, intStyle);
      putInt(5, r, bucket.transferRevenue, rupiahStyle);
      putInt(6, r, bucket.totalRevenue, rupiahStyle);
    }

    if (rows.isNotEmpty) {
      final totalRow = dataStartRow + rows.length;
      final firstExcelRow = dataStartRow + 1;
      final lastExcelRow = totalRow;
      sheet.setRowHeight(totalRow, 22);
      putText(0, totalRow, 'TOTAL', totalLabelStyle);
      putFormula(1, totalRow, 'SUM(B$firstExcelRow:B$lastExcelRow)', totalIntStyle);
      putFormula(2, totalRow, 'SUM(C$firstExcelRow:C$lastExcelRow)', totalIntStyle);
      putFormula(
        3,
        totalRow,
        'SUM(D$firstExcelRow:D$lastExcelRow)',
        totalRupiahStyle,
      );
      putFormula(4, totalRow, 'SUM(E$firstExcelRow:E$lastExcelRow)', totalIntStyle);
      putFormula(
        5,
        totalRow,
        'SUM(F$firstExcelRow:F$lastExcelRow)',
        totalRupiahStyle,
      );
      putFormula(
        6,
        totalRow,
        'SUM(G$firstExcelRow:G$lastExcelRow)',
        totalRupiahStyle,
      );
    }

    for (final entry in widths.entries) {
      sheet.setColumnWidth(
        entry.key,
        entry.value.clamp(14, 34).toDouble(),
      );
    }
  }

  static void _writeOrdersSheet(
    Sheet sheet, {
    required SalesReportData report,
    required CellStyle headerStyle,
    required CellStyle headerNumStyle,
    required CellStyle textStyle,
    required CellStyle rupiahStyle,
    required CellStyle totalLabelStyle,
    required CellStyle totalRupiahStyle,
  }) {
    final widths = <int, int>{};

    void putText(int col, int row, String value, CellStyle style) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        ..value = TextCellValue(value)
        ..cellStyle = style;
      widths[col] = math.max(widths[col] ?? 12, value.length + 4);
    }

    sheet.setRowHeight(0, 24);
    const headers = <({String label, bool isNumeric})>[
      (label: 'Kode Pesanan', isNumeric: false),
      (label: 'Tanggal & Jam', isNumeric: false),
      (label: 'Nama Pelanggan', isNumeric: false),
      (label: 'Item', isNumeric: false),
      (label: 'Metode', isNumeric: false),
      (label: 'Status Bayar', isNumeric: false),
      (label: 'Status Kirim', isNumeric: false),
      (label: 'Total', isNumeric: true),
    ];

    for (var c = 0; c < headers.length; c++) {
      putText(
        c,
        0,
        headers[c].label,
        headers[c].isNumeric ? headerNumStyle : headerStyle,
      );
    }

    final rows = report.orderRows;
    for (var i = 0; i < rows.length; i++) {
      final r = i + 1;
      final row = rows[i];
      putText(0, r, row.orderCode, textStyle);
      putText(1, r, _dateTimeFmt.format(row.createdAtLocal), textStyle);
      putText(2, r, row.customerName, textStyle);
      putText(3, r, row.itemsSummary, textStyle);
      putText(4, r, row.paymentMethodLabel, textStyle);
      putText(5, r, row.paymentStatus, textStyle);
      putText(6, r, row.fulfillmentStatus, textStyle);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: r))
        ..value = IntCellValue(row.totalAmount)
        ..cellStyle = rupiahStyle;
      widths[7] = math.max(widths[7] ?? 16, row.totalAmount.toString().length + 8);
    }

    if (rows.isNotEmpty) {
      final totalRow = rows.length + 1;
      final lastExcelRow = rows.length + 1;
      sheet.setRowHeight(totalRow, 22);
      putText(0, totalRow, 'TOTAL', totalLabelStyle);
      for (var c = 1; c < 7; c++) {
        putText(
          c,
          totalRow,
          c == 1 ? '${rows.length} pesanan' : '',
          totalLabelStyle,
        );
      }
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
        ..value = FormulaCellValue('SUM(H2:H$lastExcelRow)')
        ..cellStyle = totalRupiahStyle;
    }

    for (final entry in widths.entries) {
      sheet.setColumnWidth(
        entry.key,
        entry.value.clamp(14, 44).toDouble(),
      );
    }
  }

  static void _writeProductsSheet(
    Sheet sheet, {
    required SalesReportData report,
    required CellStyle headerStyle,
    required CellStyle headerNumStyle,
    required CellStyle textStyle,
    required CellStyle intStyle,
    required CellStyle rupiahStyle,
    required CellStyle totalLabelStyle,
    required CellStyle totalIntStyle,
    required CellStyle totalRupiahStyle,
  }) {
    final widths = <int, int>{};

    void putText(int col, int row, String value, CellStyle style) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
        ..value = TextCellValue(value)
        ..cellStyle = style;
      widths[col] = math.max(widths[col] ?? 14, value.length + 4);
    }

    sheet.setRowHeight(0, 24);
    const headers = <({String label, bool isNumeric})>[
      (label: 'Produk', isNumeric: false),
      (label: 'Jumlah Terjual', isNumeric: true),
      (label: 'Omzet', isNumeric: true),
    ];

    for (var c = 0; c < headers.length; c++) {
      putText(
        c,
        0,
        headers[c].label,
        headers[c].isNumeric ? headerNumStyle : headerStyle,
      );
    }

    final rows = report.productRows;
    for (var i = 0; i < rows.length; i++) {
      final r = i + 1;
      final item = rows[i];
      putText(0, r, item.productName, textStyle);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r))
        ..value = IntCellValue(item.qtySold)
        ..cellStyle = intStyle;
      widths[1] = math.max(widths[1] ?? 14, item.qtySold.toString().length + 6);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r))
        ..value = IntCellValue(item.revenue)
        ..cellStyle = rupiahStyle;
      widths[2] = math.max(widths[2] ?? 18, item.revenue.toString().length + 8);
    }

    if (rows.isNotEmpty) {
      final totalRow = rows.length + 1;
      final lastExcelRow = rows.length + 1;
      sheet.setRowHeight(totalRow, 22);
      putText(0, totalRow, 'TOTAL', totalLabelStyle);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: totalRow))
        ..value = FormulaCellValue('SUM(B2:B$lastExcelRow)')
        ..cellStyle = totalIntStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: totalRow))
        ..value = FormulaCellValue('SUM(C2:C$lastExcelRow)')
        ..cellStyle = totalRupiahStyle;
    }

    for (final entry in widths.entries) {
      sheet.setColumnWidth(
        entry.key,
        entry.value.clamp(14, 40).toDouble(),
      );
    }
  }

  /// Menyempurnakan XML hasil `excel` 4.0.6:
  /// 1. Menambahkan `applyFont="1"`, `applyNumberFormat="1"`, `applyBorder="1"`
  ///    pada `<xf>` di `xl/styles.xml` agar warna/tebal/Rp tampil di semua reader.
  /// 2. Menambahkan `<pane ... state="frozen"/>` pada setiap worksheet.
  static Uint8List _postProcessOpenXml(
    Uint8List rawBytes, {
    required Map<String, int> freezeRowsBySheet,
  }) {
    final inputArchive = ZipDecoder().decodeBytes(rawBytes);
    final sheetPathToFreezeRows = _resolveSheetPaths(
      inputArchive,
      freezeRowsBySheet,
    );

    final outArchive = Archive();
    for (final file in inputArchive.files) {
      if (!file.isFile) continue;
      final rawContent = file.content as List<int>;
      List<int> updated = rawContent;

      if (file.name == 'xl/styles.xml') {
        final xml = utf8.decode(rawContent);
        updated = utf8.encode(_patchStylesXml(xml));
      } else if (sheetPathToFreezeRows.containsKey(file.name)) {
        final freezeRows = sheetPathToFreezeRows[file.name]!;
        final xml = utf8.decode(rawContent);
        updated = utf8.encode(_injectFreezePane(xml, freezeRows));
      }

      outArchive.addFile(ArchiveFile(file.name, updated.length, updated));
    }

    final encoded = ZipEncoder().encode(outArchive);
    if (encoded == null) {
      return rawBytes;
    }
    return Uint8List.fromList(encoded);
  }

  static Map<String, int> _resolveSheetPaths(
    Archive archive,
    Map<String, int> freezeRowsBySheet,
  ) {
    final workbookFile = archive.findFile('xl/workbook.xml');
    final relsFile = archive.findFile('xl/_rels/workbook.xml.rels');
    if (workbookFile == null || relsFile == null) return const {};

    final workbookXml = utf8.decode(workbookFile.content as List<int>);
    final relsXml = utf8.decode(relsFile.content as List<int>);

    final rIdToTarget = <String, String>{};
    final relRegex = RegExp(r'<Relationship\b([^>]*)>');
    final idRegex = RegExp(r'\bId="([^"]+)"');
    final targetRegex = RegExp(r'\bTarget="([^"]+)"');
    for (final match in relRegex.allMatches(relsXml)) {
      final attrs = match.group(1)!;
      final id = idRegex.firstMatch(attrs)?.group(1);
      final target = targetRegex.firstMatch(attrs)?.group(1);
      if (id != null && target != null) {
        rIdToTarget[id] = target.startsWith('/')
            ? target.substring(1)
            : 'xl/$target';
      }
    }

    final result = <String, int>{};
    final sheetRegex = RegExp(r'<sheet\b([^>]*)>');
    final nameRegex = RegExp(r'\bname="([^"]+)"');
    final rIdRegex = RegExp(r'\br:id="([^"]+)"');
    for (final match in sheetRegex.allMatches(workbookXml)) {
      final attrs = match.group(1)!;
      final name = nameRegex.firstMatch(attrs)?.group(1);
      final rId = rIdRegex.firstMatch(attrs)?.group(1);
      if (name == null || rId == null) continue;
      final freezeRows = freezeRowsBySheet[name];
      final path = rIdToTarget[rId];
      if (freezeRows != null && freezeRows > 0 && path != null) {
        result[path] = freezeRows;
      }
    }
    return result;
  }

  static String _patchStylesXml(String xml) {
    final startIdx = xml.indexOf('<cellXfs');
    final endIdx = xml.indexOf('</cellXfs>');
    if (startIdx == -1 || endIdx == -1) return xml;

    final section = xml.substring(startIdx, endIdx);
    final patchedSection = section.replaceAllMapped(
      RegExp(r'<xf\b([^>]*?)(/?)>'),
      (m) {
        var attrs = m.group(1)!;
        final closing = m.group(2)!;

        final fontId = RegExp(r'\bfontId="(\d+)"').firstMatch(attrs)?.group(1);
        if (fontId != null && fontId != '0' && !attrs.contains('applyFont=')) {
          attrs = '$attrs applyFont="1"';
        }
        final numFmtId = RegExp(
          r'\bnumFmtId="(\d+)"',
        ).firstMatch(attrs)?.group(1);
        if (numFmtId != null &&
            numFmtId != '0' &&
            !attrs.contains('applyNumberFormat=')) {
          attrs = '$attrs applyNumberFormat="1"';
        }
        final borderId = RegExp(
          r'\bborderId="(\d+)"',
        ).firstMatch(attrs)?.group(1);
        if (borderId != null &&
            borderId != '0' &&
            !attrs.contains('applyBorder=')) {
          attrs = '$attrs applyBorder="1"';
        }
        return '<xf$attrs$closing>';
      },
    );

    return '${xml.substring(0, startIdx)}$patchedSection${xml.substring(endIdx)}';
  }

  static String _injectFreezePane(String xml, int freezeRows) {
    if (freezeRows <= 0 || xml.contains('<pane ')) return xml;
    final topLeftCell = 'A${freezeRows + 1}';
    final paneTag =
        '<pane ySplit="$freezeRows" topLeftCell="$topLeftCell" activePane="bottomLeft" state="frozen"/>';

    final selfClosing = RegExp(r'<sheetView\b([^>]*?)/>');
    if (selfClosing.hasMatch(xml)) {
      return xml.replaceFirstMapped(
        selfClosing,
        (m) => '<sheetView${m.group(1)}>$paneTag</sheetView>',
      );
    }

    final openTag = RegExp(r'<sheetView\b([^>]*?)>');
    if (openTag.hasMatch(xml)) {
      return xml.replaceFirstMapped(
        openTag,
        (m) => '<sheetView${m.group(1)}>$paneTag',
      );
    }
    return xml;
  }
}
