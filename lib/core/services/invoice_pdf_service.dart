import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/invoices/data/models/invoice_model.dart';

class InvoicePdfService {
  InvoicePdfService._();

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  static bool _containsArabic(String text) => _arabicRegex.hasMatch(text);

  static pw.TextDirection _directionFor(String text) =>
      _containsArabic(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr;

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
  }) {
    final dir = _directionFor(text);
    return pw.Directionality(
      textDirection: dir,
      child: pw.Text(
        text,
        textDirection: dir,
        textAlign: textAlign,
        style: style,
      ),
    );
  }

  static Future<Uint8List> buildReceiptPdf({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
  }) async {
    pw.Font? regularFont;
    pw.Font? boldFont;
    try {
      regularFont = await PdfGoogleFonts.cairoRegular();
      boldFont = await PdfGoogleFonts.cairoBold();
    } catch (_) {
      // Offline fallback to built-in PDF font if Google Fonts cannot be fetched.
    }

    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pageDirection = isArabicLocale
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final baseStyle = pw.TextStyle(
      font: regularFont,
      fontBold: boldFont,
      fontSize: 10.5,
    );
    final boldStyle = pw.TextStyle(
      font: boldFont ?? regularFont,
      fontBold: boldFont,
      fontWeight: pw.FontWeight.bold,
      fontSize: 10.5,
    );

    final pdf = pw.Document(
      theme: (regularFont != null && boldFont != null)
          ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
          : null,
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

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: pageDirection,
        margin: const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: _smartText(
                  storeName,
                  style: boldStyle.copyWith(fontSize: 20),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: _smartText(
                  '${'invoice_label'.tr} ${invoice.displayNumber}',
                  style: baseStyle.copyWith(fontSize: 12),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.SizedBox(height: 6),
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
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.6,
                ),
                columnWidths: const {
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
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: _smartText(
                              header,
                              style: boldStyle.copyWith(fontSize: 10.5),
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
                      '${_fmt(item.lineTotal)} $currency',
                    ];
                    return pw.TableRow(
                      children: cells
                          .map(
                            (cellText) => pw.Padding(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 5,
                              ),
                              child: _smartText(
                                cellText,
                                style: baseStyle.copyWith(fontSize: 10),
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
              pw.SizedBox(height: 14),
              pw.Divider(),
              _pdfMetaRow(
                'subtotal_label'.tr,
                '${_fmt(invoice.subtotal)} $currency',
                baseStyle: baseStyle,
                boldStyle: boldStyle,
              ),
              if (invoice.discount > 0)
                _pdfMetaRow(
                  'discount_label'.tr,
                  '- ${_fmt(invoice.discount)} $currency',
                  baseStyle: baseStyle,
                  boldStyle: boldStyle,
                ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _smartText(
                    'final_total_label'.tr,
                    style: boldStyle.copyWith(fontSize: 14),
                  ),
                  _smartText(
                    '${_fmt(invoice.total)} $currency',
                    style: boldStyle.copyWith(fontSize: 15),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Center(
                child: _smartText(
                  'receipt_thank_you'.tr,
                  style: baseStyle.copyWith(
                    fontSize: 11,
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
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'invoice_${invoice.clientInvoiceId}.pdf',
    );
  }
}
