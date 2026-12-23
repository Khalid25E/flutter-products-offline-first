import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../features/invoices/data/models/invoice_model.dart';
import 'pdf_font_helper.dart';

class InvoicePdfService {
  InvoicePdfService._();

  static bool _containsArabic(String text) => PdfFontHelper.containsArabic(text);

  static pw.TextDirection _directionFor(String text) =>
      PdfFontHelper.directionFor(text);

  static String _fmt(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  static String _fmtDate(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.year}/${date.month}/${date.day}  $h:$m';
  }

  static pw.Widget _smartText(
    String text, {
    pw.TextStyle? style,
    pw.TextAlign? textAlign,
    int? maxLines,
  }) {
    final dir = _directionFor(text);
    return pw.Directionality(
      textDirection: dir,
      child: pw.Text(
        text,
        textDirection: dir,
        textAlign: textAlign,
        maxLines: maxLines,
        style: style,
      ),
    );
  }

  static Future<Uint8List> buildReceiptPdf({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    bool compact80mm = false,
  }) async {
    final fonts = await PdfFontHelper.loadCairoFonts();
    final regularFont = fonts.regular;
    final boldFont = fonts.bold;

    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(
      currency,
      isArabicLocale,
    );
    final pageDirection = isArabicLocale
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final fontSize = compact80mm ? 8.0 : 10.5;
    final headerFontSize = compact80mm ? 7.5 : 10.5;
    final titleSize = compact80mm ? 13.5 : 20.0;
    final baseStyle = pw.TextStyle(
      font: regularFont,
      fontBold: boldFont,
      fontSize: fontSize,
    );
    final boldStyle = pw.TextStyle(
      font: boldFont,
      fontBold: boldFont,
      fontWeight: pw.FontWeight.bold,
      fontSize: fontSize,
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    final paymentLabel = invoice.isCredit
        ? 'payment_credit'.tr
        : 'payment_cash'.tr;
    final paidLabel = invoice.isPaid
        ? 'status_paid'.tr
        : 'status_unpaid_debt'.tr;

    final headers = [
      'product_name_label'.tr,
      'qty_short'.tr,
      'price_label'.tr,
      'line_total_label'.tr,
    ];

    final format = compact80mm
        ? const PdfPageFormat(
            80 * PdfPageFormat.mm,
            double.infinity,
            marginAll: 5 * PdfPageFormat.mm,
          )
        : PdfPageFormat.a5;

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        textDirection: pageDirection,
        margin: compact80mm
            ? const pw.EdgeInsets.all(5 * PdfPageFormat.mm)
            : const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: _smartText(
                  storeName,
                  style: boldStyle.copyWith(fontSize: titleSize),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.SizedBox(height: compact80mm ? 2 : 4),
              pw.Center(
                child: _smartText(
                  '${'invoice_label'.tr} ${invoice.displayNumber}',
                  style: baseStyle.copyWith(
                    fontSize: compact80mm ? 9.5 : 12,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.SizedBox(height: compact80mm ? 6 : 10),
              pw.Divider(),
              pw.SizedBox(height: compact80mm ? 4 : 6),
              _pdfMetaRow(
                'date_label'.tr,
                _fmtDate(invoice.createdAt),
                baseStyle: baseStyle,
                boldStyle: boldStyle,
              ),
              if (invoice.cashierName != null &&
                  invoice.cashierName!.isNotEmpty)
                _pdfMetaRow(
                  'cashier_label'.tr,
                  invoice.cashierName!,
                  baseStyle: baseStyle,
                  boldStyle: boldStyle,
                ),
              _pdfMetaRow(
                'payment_method_label'.tr,
                paymentLabel,
                baseStyle: baseStyle,
                boldStyle: boldStyle,
              ),
              if (invoice.customerName != null &&
                  invoice.customerName!.isNotEmpty)
                _pdfMetaRow(
                  'customer_name_label'.tr,
                  invoice.customerName!,
                  baseStyle: baseStyle,
                  boldStyle: boldStyle,
                ),
              _pdfMetaRow(
                'payment_status_label'.tr,
                paidLabel,
                baseStyle: baseStyle,
                boldStyle: boldStyle,
              ),
              pw.SizedBox(height: compact80mm ? 8 : 12),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.6,
                ),
                columnWidths: compact80mm
                    ? const {
                        0: pw.FlexColumnWidth(2.4),
                        1: pw.FlexColumnWidth(1.15),
                        2: pw.FlexColumnWidth(1.25),
                        3: pw.FlexColumnWidth(1.9),
                      }
                    : const {
                        0: pw.FlexColumnWidth(3),
                        1: pw.FlexColumnWidth(1.1),
                        2: pw.FlexColumnWidth(1.4),
                        3: pw.FlexColumnWidth(1.8),
                      },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    children: headers
                        .map(
                          (header) => pw.Padding(
                            padding: pw.EdgeInsets.symmetric(
                              horizontal: compact80mm ? 2.5 : 6,
                              vertical: compact80mm ? 4 : 6,
                            ),
                            child: _smartText(
                              header,
                              maxLines: 1,
                              style: boldStyle.copyWith(
                                fontSize: headerFontSize,
                              ),
                              textAlign: isArabicLocale
                                  ? pw.TextAlign.right
                                  : pw.TextAlign.left,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  ...invoice.items.map((item) {
                    final cells = [
                      item.productName,
                      '${item.quantity}',
                      _fmt(item.unitPrice),
                      '${_fmt(item.lineTotal)} $pdfCurrency',
                    ];
                    return pw.TableRow(
                      children: cells
                          .map(
                            (cellText) => pw.Padding(
                              padding: pw.EdgeInsets.symmetric(
                                horizontal: compact80mm ? 2.5 : 6,
                                vertical: compact80mm ? 3.5 : 5,
                              ),
                              child: _smartText(
                                cellText,
                                style: baseStyle.copyWith(
                                  fontSize: compact80mm ? 7.8 : 10,
                                ),
                                textAlign: _containsArabic(cellText)
                                    ? pw.TextAlign.right
                                    : (isArabicLocale
                                          ? pw.TextAlign.right
                                          : pw.TextAlign.left),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: compact80mm ? 8 : 14),
              pw.Divider(),
              _pdfMetaRow(
                'subtotal_label'.tr,
                '${_fmt(invoice.subtotal)} $pdfCurrency',
                baseStyle: baseStyle,
                boldStyle: boldStyle,
              ),
              if (invoice.discount > 0)
                _pdfMetaRow(
                  'discount_label'.tr,
                  '- ${_fmt(invoice.discount)} $pdfCurrency',
                  baseStyle: baseStyle,
                  boldStyle: boldStyle,
                ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _smartText(
                    'final_total_label'.tr,
                    style: boldStyle.copyWith(
                      fontSize: compact80mm ? 10.5 : 14,
                    ),
                  ),
                  _smartText(
                    '${_fmt(invoice.total)} $pdfCurrency',
                    style: boldStyle.copyWith(
                      fontSize: compact80mm ? 11 : 15,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: compact80mm ? 10 : 18),
              pw.Center(
                child: _smartText(
                  'receipt_thank_you'.tr,
                  style: baseStyle.copyWith(
                    fontSize: compact80mm ? 8.5 : 11,
                    color: PdfColors.grey700,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfMetaRow(
    String label,
    String value, {
    required pw.TextStyle baseStyle,
    required pw.TextStyle boldStyle,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          _smartText(label, style: baseStyle),
          pw.SizedBox(width: 8),
          pw.Flexible(
            child: _smartText(value, style: boldStyle),
          ),
        ],
      ),
    );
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
