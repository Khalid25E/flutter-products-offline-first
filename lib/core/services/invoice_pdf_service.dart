import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../features/invoices/data/models/invoice_model.dart';

class InvoicePdfService {
  InvoicePdfService._();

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

    final isArabic = Get.locale?.languageCode != 'en';
    final textDirection = isArabic
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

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

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: textDirection,
        margin: const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  storeName,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text(
                  '${'invoice_label'.tr} ${invoice.displayNumber}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.SizedBox(height: 6),
              _pdfMetaRow('date_label'.tr, _fmtDate(invoice.createdAt)),
              if (invoice.cashierName != null &&
                  invoice.cashierName!.isNotEmpty)
                _pdfMetaRow('cashier_label'.tr, invoice.cashierName!),
              _pdfMetaRow('payment_method_label'.tr, paymentLabel),
              if (invoice.customerName != null &&
                  invoice.customerName!.isNotEmpty)
                _pdfMetaRow('customer_name_label'.tr, invoice.customerName!),
              _pdfMetaRow('payment_status_label'.tr, paidLabel),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
                cellStyle: const pw.TextStyle(fontSize: 10.5),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                ),
                cellAlignment: isArabic
                    ? pw.Alignment.centerRight
                    : pw.Alignment.centerLeft,
                headers: [
                  'product_name_label'.tr,
                  'qty_short'.tr,
                  'price_label'.tr,
                  'line_total_label'.tr,
                ],
                data: invoice.items
                    .map(
                      (item) => [
                        item.productName,
                        '${item.quantity}',
                        _fmt(item.unitPrice),
                        '${_fmt(item.lineTotal)} $currency',
                      ],
                    )
                    .toList(),
              ),
              pw.SizedBox(height: 14),
              pw.Divider(),
              _pdfMetaRow(
                'subtotal_label'.tr,
                '${_fmt(invoice.subtotal)} $currency',
              ),
              if (invoice.discount > 0)
                _pdfMetaRow(
                  'discount_label'.tr,
                  '- ${_fmt(invoice.discount)} $currency',
                ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'final_total_label'.tr,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    '${_fmt(invoice.total)} $currency',
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Center(
                child: pw.Text(
                  'receipt_thank_you'.tr,
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfMetaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10.5)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
            ),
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
