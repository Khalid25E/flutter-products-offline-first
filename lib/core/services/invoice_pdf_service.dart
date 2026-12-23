import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/invoices/data/models/invoice_model.dart';
import 'pdf_raster_renderer.dart';

class InvoicePdfService {
  InvoicePdfService._();

  /// Builds a crisp 80mm (or A5) receipt PDF by rasterizing via Flutter's native
  /// HarfBuzz `TextPainter` + `Canvas` into high-DPI PNG and embedding it into PDF.
  /// Zero WebView, zero `Printing.convertHtml`, zero Arabic shaping defects.
  static Future<Uint8List> buildReceiptPdf({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    bool compact80mm = false,
  }) async {
    final page = await PdfRasterRenderer.renderReceiptPage(
      invoice: invoice,
      storeName: storeName,
      currency: currency,
      compact80mm: compact80mm,
    );
    return PdfRasterRenderer.wrapPagesInPdf([page]);
  }

  static Future<void> shareReceipt({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
  }) async {
    final bytes = await buildReceiptPdf(
      invoice: invoice,
      storeName: storeName,
      currency: currency,
      compact80mm: true,
    );
    if (bytes.isEmpty) {
      throw StateError('Generated receipt PDF is empty');
    }
    final dir = await getTemporaryDirectory();
    final safeId = invoice.clientInvoiceId.replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );
    final file = File('${dir.path}${Platform.pathSeparator}receipt_$safeId.pdf');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: '${'receipt_title'.tr} ${invoice.displayNumber} - $storeName',
      ),
    );
  }
}
