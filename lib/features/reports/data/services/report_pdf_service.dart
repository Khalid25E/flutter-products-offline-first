import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/pdf_raster_renderer.dart';
import '../models/financial_report_model.dart';

class ReportPdfService {
  ReportPdfService._();

  /// Builds a crisp A4 (single or multi-page) financial report PDF by rasterizing
  /// via Flutter's native HarfBuzz `TextPainter` + `Canvas` into high-DPI PNG pages
  /// and embedding them into `package:pdf`. Zero WebView, zero `Printing.convertHtml`.
  static Future<Uint8List> buildReportPdf({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    final pages = await PdfRasterRenderer.renderReportPages(
      report: report,
      storeName: storeName,
      currency: currency,
      periodLabel: periodLabel,
    );
    return PdfRasterRenderer.wrapPagesInPdf(pages);
  }

  static Future<void> shareReport({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    final bytes = await buildReportPdf(
      report: report,
      storeName: storeName,
      currency: currency,
      periodLabel: periodLabel,
    );
    if (bytes.isEmpty) {
      throw StateError('Generated report PDF is empty');
    }
    final fromTag =
        '${report.from.year}${report.from.month.toString().padLeft(2, '0')}${report.from.day.toString().padLeft(2, '0')}';
    final toTag =
        '${report.to.year}${report.to.month.toString().padLeft(2, '0')}${report.to.day.toString().padLeft(2, '0')}';
    final fileName = 'financial_report_${fromTag}_$toTag.pdf';

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: '${'financial_reports_title'.tr} - $storeName',
      ),
    );
  }
}
