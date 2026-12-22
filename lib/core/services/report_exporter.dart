import 'dart:typed_data';
import 'dart:ui';

import 'report_exporter_io.dart'
    if (dart.library.js_interop) 'report_exporter_web.dart'
    as impl;

enum ReportExportOutcome { exported, cancelled }

typedef SalesReportExporter =
    Future<ReportExportOutcome> Function({
      required Uint8List bytes,
      required String fileName,
      Rect? sharePositionOrigin,
    });

/// Mengunduh (Web) atau membagikan/menyimpan (Android/Mobile) file `.xlsx`
/// tanpa memerlukan izin storage legacy.
Future<ReportExportOutcome> exportSalesReportXlsx({
  required Uint8List bytes,
  required String fileName,
  Rect? sharePositionOrigin,
}) {
  return impl.exportSalesReportFile(
    bytes: bytes,
    fileName: fileName,
    sharePositionOrigin: sharePositionOrigin,
  );
}
