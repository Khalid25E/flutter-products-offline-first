import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/services/pdf_font_helper.dart';
import '../models/financial_report_model.dart';

class ReportPdfService {
  ReportPdfService._();

  static bool _containsArabic(String text) =>
      PdfFontHelper.containsArabic(text);

  static String _fmt(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  static String _fmtDateOnly(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

  static String _fmtDateTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${_fmtDateOnly(date)}  $h:$m';
  }

  static bool get _supportsNativeHtmlPdf =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Builds a clean, 100% offline HTML/CSS financial report rendered natively via
  /// Android WebView / iOS WKWebView HarfBuzz for flawless Arabic & English typography.
  static Future<String> buildReportHtml({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(
      currency,
      isArabicLocale,
    );
    final dir = isArabicLocale ? 'rtl' : 'ltr';
    final align = isArabicLocale ? 'right' : 'left';
    final fontCss = await PdfFontHelper.loadEmbeddedFontCss();

    String esc(String value) => PdfFontHelper.escapeHtml(value);

    final rangeText =
        '${_fmtDateOnly(report.from)}  —  ${_fmtDateOnly(report.to)}';

    final summaryRows = <(String, String, bool)>[
      (
        'report_total_sales'.tr,
        '${_fmt(report.totalSales)} $pdfCurrency  (${'report_invoices_count_short'.trParams({'count': '${report.invoicesCount}'})})',
        false,
      ),
      (
        'report_cash_sales'.tr,
        '${_fmt(report.cashSales)} $pdfCurrency',
        false,
      ),
      (
        'report_credit_sales'.tr,
        '${_fmt(report.creditSales)} $pdfCurrency',
        false,
      ),
      (
        'report_sales_profit'.tr,
        '${_fmt(report.totalSalesProfit)} $pdfCurrency',
        false,
      ),
      (
        'report_operating_expenses'.tr,
        '${_fmt(report.totalExpenses)} $pdfCurrency',
        false,
      ),
      (
        'report_real_net_profit'.tr,
        '${_fmt(report.realNetProfit)} $pdfCurrency',
        true,
      ),
      (
        'report_period_purchases'.tr,
        '${_fmt(report.totalPurchases)} $pdfCurrency',
        false,
      ),
      (
        'report_unpaid_debts'.tr,
        '${_fmt(report.totalUnpaidDebts)} $pdfCurrency  (${report.unpaidDebtsCount})',
        false,
      ),
    ];

    final summaryHtml = summaryRows.map((row) {
      final cls = row.$3 ? ' class="highlight"' : '';
      return '''
<tr$cls>
  <td>${esc(row.$1)}</td>
  <td class="val">${esc(row.$2)}</td>
</tr>''';
    }).join('\n');

    final topProductsHtml = report.topSellingProducts.isEmpty
        ? '<p class="empty">${esc('report_no_top_products'.tr)}</p>'
        : '''
<table>
  <thead>
    <tr>
      <th>${esc('product_name_label'.tr)}</th>
      <th class="num">${esc('qty_short'.tr)}</th>
      <th class="val">${esc('report_revenue_col'.tr)}</th>
    </tr>
  </thead>
  <tbody>
    ${report.topSellingProducts.map((item) => '''
<tr>
  <td>${esc(item.productName)}</td>
  <td class="num">${item.totalQuantity}</td>
  <td class="val">${esc('${_fmt(item.totalRevenue)} $pdfCurrency')}</td>
</tr>''').join('\n')}
  </tbody>
</table>''';

    final expensesHtml = report.expenseSummaries.isEmpty
        ? '<p class="empty">${esc('report_no_expenses'.tr)}</p>'
        : '''
<table>
  <thead>
    <tr>
      <th>${esc('report_expense_item_col'.tr)}</th>
      <th class="num">${esc('report_count_col'.tr)}</th>
      <th class="val">${esc('amount_label'.tr)}</th>
    </tr>
  </thead>
  <tbody>
    ${report.expenseSummaries.map((item) => '''
<tr>
  <td>${esc(item.label)}</td>
  <td class="num">${item.count}</td>
  <td class="val">${esc('${_fmt(item.totalAmount)} $pdfCurrency')}</td>
</tr>''').join('\n')}
  </tbody>
</table>''';

    return '''
<!DOCTYPE html>
<html lang="${isArabicLocale ? 'ar' : 'en'}" dir="$dir">
<head>
<meta charset="utf-8">
<style>
$fontCss
* { box-sizing: border-box; }
@page { size: A4; margin: 14mm; }
body {
  margin: 0;
  padding: 0;
  font-family: 'CashierakArabic', 'Noto Naskh Arabic', 'Tahoma', sans-serif;
  font-size: 13px;
  color: #111827;
  direction: $dir;
  line-height: 1.5;
  -webkit-font-smoothing: antialiased;
}
.hero {
  background: #EFF6FF;
  border: 1px solid #BFDBFE;
  border-radius: 10px;
  padding: 16px 18px;
  margin-bottom: 18px;
}
.store-title {
  margin: 0 0 4px 0;
  font-size: 21px;
  font-weight: 700;
  color: #1E40AF;
  text-align: center;
}
.report-subtitle {
  margin: 0 0 10px 0;
  font-size: 14px;
  font-weight: 700;
  color: #1F2937;
  text-align: center;
}
.hero-divider {
  border: none;
  border-top: 1px solid #BFDBFE;
  margin: 8px 0;
}
.meta-row {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  font-size: 12px;
  color: #374151;
  margin: 2px 0;
}
.section-title {
  margin: 18px 0 8px 0;
  font-size: 15px;
  font-weight: 700;
  color: #1E40AF;
}
table {
  width: 100%;
  border-collapse: collapse;
  margin-bottom: 12px;
}
th, td {
  border: 1px solid #D1D5DB;
  padding: 8px 10px;
  text-align: $align;
}
th {
  background: #F1F5F9;
  font-weight: 700;
  white-space: nowrap;
}
td.val, th.val {
  font-weight: 700;
  white-space: nowrap;
}
td.num, th.num {
  text-align: center;
  white-space: nowrap;
}
tr.highlight td {
  background: #ECFDF5;
  color: #047857;
  font-weight: 700;
  font-size: 14px;
}
.empty {
  color: #6B7280;
  margin: 6px 0 14px 0;
}
.footer {
  margin-top: 22px;
  text-align: center;
  font-size: 11px;
  color: #6B7280;
}
</style>
</head>
<body>
  <div class="hero">
    <h1 class="store-title">${esc(storeName)}</h1>
    <p class="report-subtitle">${esc('financial_reports_title'.tr)}</p>
    <hr class="hero-divider">
    <div class="meta-row">
      <strong>${esc('${'report_period_label'.tr}: $periodLabel')}</strong>
      <span>${esc(rangeText)}</span>
    </div>
    <div class="meta-row">
      <span>${esc('report_generated_at'.tr)}</span>
      <span>${esc(_fmtDateTime(DateTime.now()))}</span>
    </div>
  </div>

  <h2 class="section-title">${esc('report_summary_section'.tr)}</h2>
  <table>
    <tbody>
      $summaryHtml
    </tbody>
  </table>

  <h2 class="section-title">${esc('report_top_products_section'.tr)}</h2>
  $topProductsHtml

  <h2 class="section-title">${esc('report_expenses_summary_section'.tr)}</h2>
  $expensesHtml

  <div class="footer">${esc('app_name'.tr)}</div>
</body>
</html>
''';
  }

  static Future<Uint8List> buildReportPdf({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    if (_supportsNativeHtmlPdf) {
      try {
        final html = await buildReportHtml(
          report: report,
          storeName: storeName,
          currency: currency,
          periodLabel: periodLabel,
        );
        // ignore: deprecated_member_use
        final nativeBytes = await Printing.convertHtml(
          html: html,
          format: PdfPageFormat.a4,
        );
        if (nativeBytes.isNotEmpty) {
          return nativeBytes;
        }
      } catch (_) {
        // Silently fall back to package:pdf in headless test / unsupported environments.
      }
    }

    return _buildFallbackPackagePdf(
      report: report,
      storeName: storeName,
      currency: currency,
      periodLabel: periodLabel,
    );
  }

  static Future<Uint8List> _buildFallbackPackagePdf({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    final fonts = await PdfFontHelper.loadCairoFonts();
    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(
      currency,
      isArabicLocale,
    );
    final pageDirection = isArabicLocale
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final baseStyle = pw.TextStyle(
      font: fonts.regular,
      fontBold: fonts.bold,
      fontSize: 10.5,
    );
    final boldStyle = pw.TextStyle(
      font: fonts.bold,
      fontBold: fonts.bold,
      fontWeight: pw.FontWeight.bold,
      fontSize: 10.5,
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
    );

    final rangeText =
        '${_fmtDateOnly(report.from)}  —  ${_fmtDateOnly(report.to)}';

    final summaryRows = <(String, String, bool)>[
      (
        'report_total_sales'.tr,
        '${_fmt(report.totalSales)} $pdfCurrency  (${'report_invoices_count_short'.trParams({'count': '${report.invoicesCount}'})})',
        false,
      ),
      (
        'report_cash_sales'.tr,
        '${_fmt(report.cashSales)} $pdfCurrency',
        false,
      ),
      (
        'report_credit_sales'.tr,
        '${_fmt(report.creditSales)} $pdfCurrency',
        false,
      ),
      (
        'report_sales_profit'.tr,
        '${_fmt(report.totalSalesProfit)} $pdfCurrency',
        false,
      ),
      (
        'report_operating_expenses'.tr,
        '${_fmt(report.totalExpenses)} $pdfCurrency',
        false,
      ),
      (
        'report_real_net_profit'.tr,
        '${_fmt(report.realNetProfit)} $pdfCurrency',
        true,
      ),
      (
        'report_period_purchases'.tr,
        '${_fmt(report.totalPurchases)} $pdfCurrency',
        false,
      ),
      (
        'report_unpaid_debts'.tr,
        '${_fmt(report.totalUnpaidDebts)} $pdfCurrency  (${report.unpaidDebtsCount})',
        false,
      ),
    ];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pageDirection,
        margin: const pw.EdgeInsets.all(26),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 12),
          child: PdfFontHelper.smartText(
            '${'app_name'.tr}  •  ${context.pageNumber} / ${context.pagesCount}',
            style: baseStyle.copyWith(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#EFF6FF'),
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(
                color: PdfColor.fromHex('#BFDBFE'),
                width: 0.8,
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: PdfFontHelper.smartText(
                    storeName,
                    style: boldStyle.copyWith(
                      fontSize: 19,
                      color: PdfColor.fromHex('#1E40AF'),
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: PdfFontHelper.smartText(
                    'financial_reports_title'.tr,
                    style: boldStyle.copyWith(fontSize: 13),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColor.fromHex('#BFDBFE')),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    PdfFontHelper.smartText(
                      '${'report_period_label'.tr}: $periodLabel',
                      style: boldStyle.copyWith(fontSize: 10),
                    ),
                    PdfFontHelper.smartText(
                      rangeText,
                      style: baseStyle.copyWith(fontSize: 10),
                    ),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    PdfFontHelper.smartText(
                      'report_generated_at'.tr,
                      style: baseStyle.copyWith(
                        fontSize: 9.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                    PdfFontHelper.smartText(
                      _fmtDateTime(DateTime.now()),
                      style: baseStyle.copyWith(
                        fontSize: 9.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 18),

          // Financial Summary Section
          _sectionHeading('report_summary_section'.tr, boldStyle),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
            columnWidths: const {
              0: pw.FlexColumnWidth(2.4),
              1: pw.FlexColumnWidth(2.2),
            },
            children: summaryRows.map((row) {
              final isHighlight = row.$3;
              return pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: isHighlight
                      ? PdfColor.fromHex('#ECFDF5')
                      : PdfColors.white,
                ),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: PdfFontHelper.smartText(
                      row.$1,
                      style: isHighlight
                          ? boldStyle.copyWith(
                              fontSize: 11.5,
                              color: PdfColor.fromHex('#047857'),
                            )
                          : baseStyle,
                      textAlign: isArabicLocale
                          ? pw.TextAlign.right
                          : pw.TextAlign.left,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: PdfFontHelper.smartText(
                      row.$2,
                      style: isHighlight
                          ? boldStyle.copyWith(
                              fontSize: 12,
                              color: PdfColor.fromHex('#047857'),
                            )
                          : boldStyle,
                      textAlign: _containsArabic(row.$2)
                          ? pw.TextAlign.right
                          : (isArabicLocale
                                ? pw.TextAlign.right
                                : pw.TextAlign.left),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),

          pw.SizedBox(height: 18),

          // Top Selling Products Section
          _sectionHeading('report_top_products_section'.tr, boldStyle),
          pw.SizedBox(height: 8),
          if (report.topSellingProducts.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 8),
              child: PdfFontHelper.smartText(
                'report_no_top_products'.tr,
                style: baseStyle.copyWith(color: PdfColors.grey600),
              ),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
              columnWidths: const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.3),
                2: pw.FlexColumnWidth(1.8),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    'product_name_label'.tr,
                    'qty_short'.tr,
                    'report_revenue_col'.tr,
                  ]
                      .map(
                        (header) => pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: PdfFontHelper.smartText(
                            header,
                            style: boldStyle.copyWith(fontSize: 10),
                            textAlign: isArabicLocale
                                ? pw.TextAlign.right
                                : pw.TextAlign.left,
                          ),
                        ),
                      )
                      .toList(),
                ),
                ...report.topSellingProducts.map((item) {
                  final cells = [
                    item.productName,
                    '${item.totalQuantity}',
                    '${_fmt(item.totalRevenue)} $pdfCurrency',
                  ];
                  return pw.TableRow(
                    children: cells
                        .map(
                          (cellText) => pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            child: PdfFontHelper.smartText(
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

          pw.SizedBox(height: 18),

          // Expenses Summary Section
          _sectionHeading('report_expenses_summary_section'.tr, boldStyle),
          pw.SizedBox(height: 8),
          if (report.expenseSummaries.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 8),
              child: PdfFontHelper.smartText(
                'report_no_expenses'.tr,
                style: baseStyle.copyWith(color: PdfColors.grey600),
              ),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
              columnWidths: const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.2),
                2: pw.FlexColumnWidth(1.8),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    'report_expense_item_col'.tr,
                    'report_count_col'.tr,
                    'amount_label'.tr,
                  ]
                      .map(
                        (header) => pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: PdfFontHelper.smartText(
                            header,
                            style: boldStyle.copyWith(fontSize: 10),
                            textAlign: isArabicLocale
                                ? pw.TextAlign.right
                                : pw.TextAlign.left,
                          ),
                        ),
                      )
                      .toList(),
                ),
                ...report.expenseSummaries.map((item) {
                  final cells = [
                    item.label,
                    '${item.count}',
                    '${_fmt(item.totalAmount)} $pdfCurrency',
                  ];
                  return pw.TableRow(
                    children: cells
                        .map(
                          (cellText) => pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            child: PdfFontHelper.smartText(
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
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _sectionHeading(String title, pw.TextStyle boldStyle) {
    return PdfFontHelper.smartText(
      title,
      style: boldStyle.copyWith(
        fontSize: 12.5,
        color: PdfColor.fromHex('#1E40AF'),
      ),
    );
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
    final fromTag =
        '${report.from.year}${report.from.month.toString().padLeft(2, '0')}${report.from.day.toString().padLeft(2, '0')}';
    final toTag =
        '${report.to.year}${report.to.month.toString().padLeft(2, '0')}${report.to.day.toString().padLeft(2, '0')}';
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'financial_report_${fromTag}_$toTag.pdf',
    );
  }
}
