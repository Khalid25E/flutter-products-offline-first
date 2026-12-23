import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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

  static bool get _supportsNativeHtmlPdf =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Builds a clean, 100% offline HTML/CSS receipt template rendered natively via
  /// Android WebView / iOS WKWebView HarfBuzz for flawless Arabic & English typography.
  static Future<String> buildReceiptHtml({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    bool compact80mm = false,
  }) async {
    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(
      currency,
      isArabicLocale,
    );
    final dir = isArabicLocale ? 'rtl' : 'ltr';
    final align = isArabicLocale ? 'right' : 'left';
    final fontCss = await PdfFontHelper.loadEmbeddedFontCss();

    final paymentLabel = invoice.isCredit
        ? 'payment_credit'.tr
        : 'payment_cash'.tr;
    final paidLabel = invoice.isPaid
        ? 'status_paid'.tr
        : 'status_unpaid_debt'.tr;

    String esc(String value) => PdfFontHelper.escapeHtml(value);

    final metaRows = <String>[
      _htmlMetaRow('date_label'.tr, _fmtDate(invoice.createdAt)),
      if (invoice.cashierName != null && invoice.cashierName!.isNotEmpty)
        _htmlMetaRow('cashier_label'.tr, invoice.cashierName!),
      _htmlMetaRow('payment_method_label'.tr, paymentLabel),
      if (invoice.customerName != null && invoice.customerName!.isNotEmpty)
        _htmlMetaRow('customer_name_label'.tr, invoice.customerName!),
      _htmlMetaRow('payment_status_label'.tr, paidLabel),
    ].join('\n');

    final itemRows = invoice.items.map((item) {
      return '''
<tr>
  <td class="col-name">${esc(item.productName)}</td>
  <td class="col-num">${item.quantity}</td>
  <td class="col-num">${esc(_fmt(item.unitPrice))}</td>
  <td class="col-total">${esc('${_fmt(item.lineTotal)} $pdfCurrency')}</td>
</tr>''';
    }).join('\n');

    final discountHtml = invoice.discount > 0
        ? _htmlMetaRow(
            'discount_label'.tr,
            '- ${_fmt(invoice.discount)} $pdfCurrency',
          )
        : '';

    final bodyFontSize = compact80mm ? '10px' : '12.5px';
    final titleFontSize = compact80mm ? '16px' : '21px';
    final totalFontSize = compact80mm ? '13px' : '16px';
    final cellPadding = compact80mm ? '4px 3px' : '7px 8px';

    return '''
<!DOCTYPE html>
<html lang="${isArabicLocale ? 'ar' : 'en'}" dir="$dir">
<head>
<meta charset="utf-8">
<style>
$fontCss
* { box-sizing: border-box; }
@page { margin: ${compact80mm ? '4mm' : '12mm'}; }
body {
  margin: 0;
  padding: 0;
  font-family: 'CashierakArabic', 'Noto Naskh Arabic', 'Tahoma', sans-serif;
  font-size: $bodyFontSize;
  color: #111827;
  direction: $dir;
  line-height: 1.45;
  -webkit-font-smoothing: antialiased;
}
.header {
  text-align: center;
  margin-bottom: ${compact80mm ? '8px' : '12px'};
}
.store-name {
  font-size: $titleFontSize;
  font-weight: 700;
  color: #1E40AF;
  margin: 0 0 3px 0;
}
.invoice-num {
  font-size: ${compact80mm ? '10.5px' : '13px'};
  color: #4B5563;
  margin: 0;
}
.divider {
  border: none;
  border-top: 1px dashed #CBD5E1;
  margin: ${compact80mm ? '7px 0' : '10px 0'};
}
.meta-row {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 8px;
  margin: 2px 0;
}
.meta-label { color: #4B5563; }
.meta-value { font-weight: 700; text-align: ${isArabicLocale ? 'left' : 'right'}; }
table {
  width: 100%;
  border-collapse: collapse;
  margin: ${compact80mm ? '8px 0' : '12px 0'};
}
th, td {
  border: 1px solid #D1D5DB;
  padding: $cellPadding;
  text-align: $align;
  vertical-align: middle;
}
th {
  background-color: #F1F5F9;
  font-weight: 700;
  white-space: nowrap;
  font-size: ${compact80mm ? '9.5px' : '12px'};
}
.col-name { word-break: break-word; }
.col-num { text-align: center; white-space: nowrap; }
.col-total { white-space: nowrap; font-weight: 700; }
.total-row {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  font-size: $totalFontSize;
  font-weight: 700;
  color: #111827;
  margin-top: 6px;
}
.footer {
  text-align: center;
  margin-top: ${compact80mm ? '12px' : '18px'};
  color: #6B7280;
  font-size: ${compact80mm ? '9.5px' : '11.5px'};
}
</style>
</head>
<body>
  <div class="header">
    <h1 class="store-name">${esc(storeName)}</h1>
    <p class="invoice-num">${esc('${'invoice_label'.tr} ${invoice.displayNumber}')}</p>
  </div>
  <hr class="divider">
  $metaRows
  <table>
    <thead>
      <tr>
        <th>${esc('product_name_label'.tr)}</th>
        <th class="col-num">${esc('qty_short'.tr)}</th>
        <th class="col-num">${esc('price_label'.tr)}</th>
        <th class="col-total">${esc('line_total_label'.tr)}</th>
      </tr>
    </thead>
    <tbody>
      $itemRows
    </tbody>
  </table>
  <hr class="divider">
  ${_htmlMetaRow('subtotal_label'.tr, '${_fmt(invoice.subtotal)} $pdfCurrency')}
  $discountHtml
  <div class="total-row">
    <span>${esc('final_total_label'.tr)}</span>
    <span>${esc('${_fmt(invoice.total)} $pdfCurrency')}</span>
  </div>
  <div class="footer">${esc('receipt_thank_you'.tr)}</div>
</body>
</html>
''';
  }

  static String _htmlMetaRow(String label, String value) {
    return '''
<div class="meta-row">
  <span class="meta-label">${PdfFontHelper.escapeHtml(label)}</span>
  <span class="meta-value">${PdfFontHelper.escapeHtml(value)}</span>
</div>''';
  }

  static PdfPageFormat _nativePageFormat({
    required InvoiceModel invoice,
    required bool compact80mm,
  }) {
    if (!compact80mm) return PdfPageFormat.a5;
    // Android WebView print adapter requires a finite page height.
    final estimatedHeightMm = (115 + invoice.items.length * 13)
        .clamp(130, 480)
        .toDouble();
    return PdfPageFormat(
      80 * PdfPageFormat.mm,
      estimatedHeightMm * PdfPageFormat.mm,
      marginAll: 4 * PdfPageFormat.mm,
    );
  }

  static Future<Uint8List> buildReceiptPdf({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    bool compact80mm = false,
  }) async {
    if (_supportsNativeHtmlPdf) {
      try {
        final html = await buildReceiptHtml(
          invoice: invoice,
          storeName: storeName,
          currency: currency,
          compact80mm: compact80mm,
        );
        // ignore: deprecated_member_use
        final nativeBytes = await Printing.convertHtml(
          html: html,
          format: _nativePageFormat(
            invoice: invoice,
            compact80mm: compact80mm,
          ),
        );
        if (nativeBytes.isNotEmpty) {
          return nativeBytes;
        }
      } catch (_) {
        // Silently fall back to package:pdf in headless test / unsupported environments.
      }
    }

    return _buildFallbackPackagePdf(
      invoice: invoice,
      storeName: storeName,
      currency: currency,
      compact80mm: compact80mm,
    );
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

  static Future<Uint8List> _buildFallbackPackagePdf({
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
