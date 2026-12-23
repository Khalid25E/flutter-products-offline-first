import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../features/invoices/data/models/invoice_model.dart';
import '../../features/reports/data/models/financial_report_model.dart';
import 'pdf_font_helper.dart';

class RenderedPdfPage {
  const RenderedPdfPage({
    required this.pngBytes,
    required this.widthPt,
    required this.heightPt,
  });

  final Uint8List pngBytes;
  final double widthPt;
  final double heightPt;
}

/// Renders Arabic & English receipts and financial reports using Flutter's native
/// HarfBuzz/ICU text engine (`TextPainter` + `Canvas` + `PictureRecorder`) into
/// crisp high-DPI PNG pages, then embeds them as `pw.Image` inside `package:pdf`.
///
/// Zero WebView, zero `Printing.convertHtml`, zero `pw.Text` Arabic shaping bugs.
class PdfRasterRenderer {
  PdfRasterRenderer._();

  static const String _fontFamily = 'Tajawal';
  static const List<String> _fontFallback = <String>[
    'Noto Sans Arabic',
    'Roboto',
    'Arial',
  ];

  static String _fmt(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  static String _fmtDateTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}  $h:$m';
  }

  static String _fmtDateOnly(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

  static TextStyle _style({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color color = const Color(0xFF111827),
    double height = 1.35,
  }) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontFamilyFallback: _fontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextPainter _layoutText(
    String text, {
    required TextStyle style,
    required double maxWidth,
    required TextDirection textDirection,
    TextAlign textAlign = TextAlign.start,
    int? maxLines,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textAlign: textAlign,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '…' : null,
    )..layout(maxWidth: maxWidth.clamp(1.0, double.infinity));
    return painter;
  }

  static TextDirection _textDirFor(String text, bool isArabicLocale) {
    if (PdfFontHelper.containsArabic(text)) return TextDirection.rtl;
    return isArabicLocale ? TextDirection.rtl : TextDirection.ltr;
  }

  /// Wraps one or more rendered PNG pages into a valid PDF document with zero `pw.Text`.
  static Future<Uint8List> wrapPagesInPdf(List<RenderedPdfPage> pages) async {
    final pdf = pw.Document();
    for (final page in pages) {
      final image = pw.MemoryImage(page.pngBytes);
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(page.widthPt, page.heightPt, marginAll: 0),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }
    return pdf.save();
  }

  /// Renders a crisp 80mm (or A5) receipt into a single exact-height PNG page.
  static Future<RenderedPdfPage> renderReceiptPage({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    bool compact80mm = true,
    double scale = 2.6,
  }) async {
    final isArabic = Get.locale?.languageCode != 'en';
    final pageDir = isArabic ? TextDirection.rtl : TextDirection.ltr;
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(currency, isArabic);

    final widthPt = compact80mm ? 80 * PdfPageFormat.mm : PdfPageFormat.a5.width;
    final margin = compact80mm ? 10.0 : 22.0;
    final contentWidth = widthPt - (margin * 2);

    final titleStyle = _style(
      fontSize: compact80mm ? 14.5 : 19,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF1E40AF),
    );
    final subTitleStyle = _style(
      fontSize: compact80mm ? 9.5 : 12,
      color: const Color(0xFF4B5563),
    );
    final baseStyle = _style(fontSize: compact80mm ? 8.5 : 10.5);
    final boldStyle = _style(
      fontSize: compact80mm ? 8.5 : 10.5,
      fontWeight: FontWeight.w700,
    );
    final headerCellStyle = _style(
      fontSize: compact80mm ? 8.0 : 10.0,
      fontWeight: FontWeight.w700,
    );
    final cellStyle = _style(fontSize: compact80mm ? 8.0 : 9.8);
    final cellBoldStyle = _style(
      fontSize: compact80mm ? 8.0 : 9.8,
      fontWeight: FontWeight.w700,
    );
    final totalStyle = _style(
      fontSize: compact80mm ? 11.5 : 14.5,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF111827),
    );
    final footerStyle = _style(
      fontSize: compact80mm ? 8.5 : 10.5,
      color: const Color(0xFF6B7280),
    );

    final paymentLabel = invoice.isCredit
        ? 'payment_credit'.tr
        : 'payment_cash'.tr;
    final paidLabel = invoice.isPaid
        ? 'status_paid'.tr
        : 'status_unpaid_debt'.tr;

    final metaEntries = <(String, String)>[
      ('date_label'.tr, _fmtDateTime(invoice.createdAt)),
      if (invoice.cashierName != null && invoice.cashierName!.isNotEmpty)
        ('cashier_label'.tr, invoice.cashierName!),
      ('payment_method_label'.tr, paymentLabel),
      if (invoice.customerName != null && invoice.customerName!.isNotEmpty)
        ('customer_name_label'.tr, invoice.customerName!),
      ('payment_status_label'.tr, paidLabel),
    ];

    final colFractions = compact80mm
        ? const <double>[0.38, 0.14, 0.18, 0.30]
        : const <double>[0.42, 0.14, 0.18, 0.26];
    final colWidths = colFractions.map((f) => contentWidth * f).toList();
    final cellPadH = compact80mm ? 3.0 : 6.0;
    final cellPadV = compact80mm ? 4.5 : 6.0;

    final headers = <String>[
      'product_name_label'.tr,
      'qty_short'.tr,
      'price_label'.tr,
      'line_total_label'.tr,
    ];

    // Pre-layout everything to compute exact receipt height without clipping or waste.
    final storeTp = _layoutText(
      storeName,
      style: titleStyle,
      maxWidth: contentWidth,
      textDirection: _textDirFor(storeName, isArabic),
      textAlign: TextAlign.center,
    );
    final invNumTp = _layoutText(
      '${'invoice_label'.tr} ${invoice.displayNumber}',
      style: subTitleStyle,
      maxWidth: contentWidth,
      textDirection: pageDir,
      textAlign: TextAlign.center,
    );

    final metaLaidOut = <(TextPainter, TextPainter, double)>[];
    for (final entry in metaEntries) {
      final lTp = _layoutText(
        entry.$1,
        style: baseStyle,
        maxWidth: contentWidth * 0.45,
        textDirection: pageDir,
      );
      final vTp = _layoutText(
        entry.$2,
        style: boldStyle,
        maxWidth: contentWidth * 0.52,
        textDirection: _textDirFor(entry.$2, isArabic),
      );
      final rowH = (lTp.height > vTp.height ? lTp.height : vTp.height) + 3.5;
      metaLaidOut.add((lTp, vTp, rowH));
    }

    final headerTps = <TextPainter>[];
    var headerRowH = 0.0;
    for (var i = 0; i < headers.length; i++) {
      final tp = _layoutText(
        headers[i],
        style: headerCellStyle,
        maxWidth: colWidths[i] - (cellPadH * 2),
        textDirection: pageDir,
        textAlign: i == 1 || i == 2 ? TextAlign.center : TextAlign.start,
        maxLines: 1,
      );
      headerTps.add(tp);
      if (tp.height > headerRowH) headerRowH = tp.height;
    }
    headerRowH += cellPadV * 2;

    final itemRowsLaidOut = <(List<TextPainter>, double)>[];
    for (final item in invoice.items) {
      final texts = <String>[
        item.productName,
        '${item.quantity}',
        _fmt(item.unitPrice),
        '${_fmt(item.lineTotal)} $pdfCurrency',
      ];
      final tps = <TextPainter>[];
      var rowH = 0.0;
      for (var i = 0; i < texts.length; i++) {
        final tp = _layoutText(
          texts[i],
          style: i == 3 ? cellBoldStyle : cellStyle,
          maxWidth: colWidths[i] - (cellPadH * 2),
          textDirection: _textDirFor(texts[i], isArabic),
          textAlign: i == 1 || i == 2 ? TextAlign.center : TextAlign.start,
        );
        tps.add(tp);
        if (tp.height > rowH) rowH = tp.height;
      }
      itemRowsLaidOut.add((tps, rowH + cellPadV * 2));
    }

    final summaryEntries = <(String, String)>[
      ('subtotal_label'.tr, '${_fmt(invoice.subtotal)} $pdfCurrency'),
      if (invoice.discount > 0)
        ('discount_label'.tr, '- ${_fmt(invoice.discount)} $pdfCurrency'),
    ];
    final summaryLaidOut = <(TextPainter, TextPainter, double)>[];
    for (final entry in summaryEntries) {
      final lTp = _layoutText(
        entry.$1,
        style: baseStyle,
        maxWidth: contentWidth * 0.45,
        textDirection: pageDir,
      );
      final vTp = _layoutText(
        entry.$2,
        style: boldStyle,
        maxWidth: contentWidth * 0.52,
        textDirection: _textDirFor(entry.$2, isArabic),
      );
      final rowH = (lTp.height > vTp.height ? lTp.height : vTp.height) + 3.5;
      summaryLaidOut.add((lTp, vTp, rowH));
    }

    final totalLabelTp = _layoutText(
      'final_total_label'.tr,
      style: totalStyle,
      maxWidth: contentWidth * 0.48,
      textDirection: pageDir,
    );
    final totalValTp = _layoutText(
      '${_fmt(invoice.total)} $pdfCurrency',
      style: totalStyle,
      maxWidth: contentWidth * 0.50,
      textDirection: _textDirFor(pdfCurrency, isArabic),
    );
    final totalRowH =
        (totalLabelTp.height > totalValTp.height
            ? totalLabelTp.height
            : totalValTp.height) +
        6.0;

    final footerTp = _layoutText(
      'receipt_thank_you'.tr,
      style: footerStyle,
      maxWidth: contentWidth,
      textDirection: pageDir,
      textAlign: TextAlign.center,
    );

    final totalHeightPt =
        margin +
        storeTp.height +
        3 +
        invNumTp.height +
        14 +
        metaLaidOut.fold<double>(0, (s, r) => s + r.$3) +
        10 +
        headerRowH +
        itemRowsLaidOut.fold<double>(0, (s, r) => s + r.$2) +
        14 +
        summaryLaidOut.fold<double>(0, (s, r) => s + r.$3) +
        4 +
        totalRowH +
        12 +
        footerTp.height +
        margin;

    // Record crisp scaled canvas.
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale);

    // Pure white background.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, widthPt, totalHeightPt),
      Paint()..color = Colors.white,
    );

    var y = margin;

    // Store title & invoice number
    storeTp.paint(canvas, Offset(margin + (contentWidth - storeTp.width) / 2, y));
    y += storeTp.height + 3;
    invNumTp.paint(
      canvas,
      Offset(margin + (contentWidth - invNumTp.width) / 2, y),
    );
    y += invNumTp.height + 7;

    _drawDivider(canvas, margin, y, contentWidth);
    y += 7;

    // Meta rows
    for (final row in metaLaidOut) {
      _paintKeyValueRow(
        canvas,
        label: row.$1,
        value: row.$2,
        left: margin,
        top: y,
        width: contentWidth,
        isRtl: isArabic,
      );
      y += row.$3;
    }

    y += 6;

    // Table header
    _drawTableRow(
      canvas,
      cells: headerTps,
      colWidths: colWidths,
      left: margin,
      top: y,
      rowHeight: headerRowH,
      padH: cellPadH,
      padV: cellPadV,
      isRtl: isArabic,
      background: const Color(0xFFF1F5F9),
      centerColumns: const {1, 2},
    );
    y += headerRowH;

    // Table items
    for (final row in itemRowsLaidOut) {
      _drawTableRow(
        canvas,
        cells: row.$1,
        colWidths: colWidths,
        left: margin,
        top: y,
        rowHeight: row.$2,
        padH: cellPadH,
        padV: cellPadV,
        isRtl: isArabic,
        centerColumns: const {1, 2},
      );
      y += row.$2;
    }

    y += 8;
    _drawDivider(canvas, margin, y, contentWidth);
    y += 6;

    // Subtotal & discount
    for (final row in summaryLaidOut) {
      _paintKeyValueRow(
        canvas,
        label: row.$1,
        value: row.$2,
        left: margin,
        top: y,
        width: contentWidth,
        isRtl: isArabic,
      );
      y += row.$3;
    }

    y += 4;
    _paintKeyValueRow(
      canvas,
      label: totalLabelTp,
      value: totalValTp,
      left: margin,
      top: y,
      width: contentWidth,
      isRtl: isArabic,
    );
    y += totalRowH + 10;

    // Thank you footer
    footerTp.paint(
      canvas,
      Offset(margin + (contentWidth - footerTp.width) / 2, y),
    );

    final pngBytes = await _finalizeCanvasToPng(
      recorder,
      widthPx: (widthPt * scale).ceil(),
      heightPx: (totalHeightPt * scale).ceil(),
    );

    return RenderedPdfPage(
      pngBytes: pngBytes,
      widthPt: widthPt,
      heightPt: totalHeightPt,
    );
  }

  /// Renders the full Financial Report across one or more A4 PNG pages automatically.
  static Future<List<RenderedPdfPage>> renderReportPages({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
    double scale = 2.0,
  }) async {
    final isArabic = Get.locale?.languageCode != 'en';
    final pageDir = isArabic ? TextDirection.rtl : TextDirection.ltr;
    final pdfCurrency = PdfFontHelper.formatPdfCurrency(currency, isArabic);

    final pageWidth = PdfPageFormat.a4.width;
    final pageHeight = PdfPageFormat.a4.height;
    const margin = 28.0;
    const footerAreaH = 26.0;
    final contentWidth = pageWidth - (margin * 2);
    final usableBottom = pageHeight - margin - footerAreaH;

    final titleStyle = _style(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF1E40AF),
    );
    final subtitleStyle = _style(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF1F2937),
    );
    final sectionStyle = _style(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF1E40AF),
    );
    final baseStyle = _style(fontSize: 10.5);
    final boldStyle = _style(fontSize: 10.5, fontWeight: FontWeight.w700);
    final mutedStyle = _style(fontSize: 9.5, color: const Color(0xFF4B5563));
    final highlightLabelStyle = _style(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF047857),
    );
    final highlightValStyle = _style(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF047857),
    );

    final pageRecorders = <(ui.PictureRecorder, Canvas)>[];
    var y = margin;

    Canvas startNewPage() {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      c.scale(scale);
      c.drawRect(
        Rect.fromLTWH(0, 0, pageWidth, pageHeight),
        Paint()..color = Colors.white,
      );
      pageRecorders.add((rec, c));
      y = margin;
      return c;
    }

    Canvas canvas = startNewPage();

    void ensureSpace(double neededHeight) {
      if (y + neededHeight > usableBottom && y > margin + 4) {
        canvas = startNewPage();
      }
    }

    // 1) Hero Header Box
    final rangeText =
        '${_fmtDateOnly(report.from)}  —  ${_fmtDateOnly(report.to)}';
    final storeTp = _layoutText(
      storeName,
      style: titleStyle,
      maxWidth: contentWidth - 32,
      textDirection: _textDirFor(storeName, isArabic),
      textAlign: TextAlign.center,
    );
    final reportTitleTp = _layoutText(
      'financial_reports_title'.tr,
      style: subtitleStyle,
      maxWidth: contentWidth - 32,
      textDirection: pageDir,
      textAlign: TextAlign.center,
    );
    final periodTp = _layoutText(
      '${'report_period_label'.tr}: $periodLabel',
      style: boldStyle.copyWith(fontSize: 10),
      maxWidth: (contentWidth - 32) * 0.55,
      textDirection: pageDir,
    );
    final rangeTp = _layoutText(
      rangeText,
      style: baseStyle.copyWith(fontSize: 10),
      maxWidth: (contentWidth - 32) * 0.42,
      textDirection: TextDirection.ltr,
    );
    final genLabelTp = _layoutText(
      'report_generated_at'.tr,
      style: mutedStyle,
      maxWidth: (contentWidth - 32) * 0.5,
      textDirection: pageDir,
    );
    final genValTp = _layoutText(
      _fmtDateTime(DateTime.now()),
      style: mutedStyle,
      maxWidth: (contentWidth - 32) * 0.45,
      textDirection: TextDirection.ltr,
    );

    final heroH =
        16 +
        storeTp.height +
        4 +
        reportTitleTp.height +
        14 +
        (periodTp.height > rangeTp.height ? periodTp.height : rangeTp.height) +
        4 +
        (genLabelTp.height > genValTp.height
            ? genLabelTp.height
            : genValTp.height) +
        16;

    final heroRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(margin, y, contentWidth, heroH),
      const Radius.circular(10),
    );
    canvas.drawRRect(heroRect, Paint()..color = const Color(0xFFEFF6FF));
    canvas.drawRRect(
      heroRect,
      Paint()
        ..color = const Color(0xFFBFDBFE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    var hy = y + 14;
    storeTp.paint(canvas, Offset(margin + (contentWidth - storeTp.width) / 2, hy));
    hy += storeTp.height + 4;
    reportTitleTp.paint(
      canvas,
      Offset(margin + (contentWidth - reportTitleTp.width) / 2, hy),
    );
    hy += reportTitleTp.height + 7;
    canvas.drawLine(
      Offset(margin + 16, hy),
      Offset(margin + contentWidth - 16, hy),
      Paint()
        ..color = const Color(0xFFBFDBFE)
        ..strokeWidth = 0.8,
    );
    hy += 7;
    _paintKeyValueRow(
      canvas,
      label: periodTp,
      value: rangeTp,
      left: margin + 16,
      top: hy,
      width: contentWidth - 32,
      isRtl: isArabic,
    );
    hy +=
        (periodTp.height > rangeTp.height ? periodTp.height : rangeTp.height) +
        4;
    _paintKeyValueRow(
      canvas,
      label: genLabelTp,
      value: genValTp,
      left: margin + 16,
      top: hy,
      width: contentWidth - 32,
      isRtl: isArabic,
    );

    y += heroH + 18;

    // Helper for drawing a section title
    void drawSectionHeading(String title) {
      final tp = _layoutText(
        title,
        style: sectionStyle,
        maxWidth: contentWidth,
        textDirection: pageDir,
      );
      ensureSpace(tp.height + 44);
      final x = isArabic ? (margin + contentWidth - tp.width) : margin;
      tp.paint(canvas, Offset(x, y));
      y += tp.height + 8;
    }

    // 2) Financial Summary Section
    drawSectionHeading('report_summary_section'.tr);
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

    final sumColWidths = <double>[contentWidth * 0.52, contentWidth * 0.48];
    for (final row in summaryRows) {
      final isHl = row.$3;
      final tps = <TextPainter>[
        _layoutText(
          row.$1,
          style: isHl ? highlightLabelStyle : baseStyle,
          maxWidth: sumColWidths[0] - 18,
          textDirection: pageDir,
        ),
        _layoutText(
          row.$2,
          style: isHl ? highlightValStyle : boldStyle,
          maxWidth: sumColWidths[1] - 18,
          textDirection: _textDirFor(row.$2, isArabic),
        ),
      ];
      final rowH =
          (tps[0].height > tps[1].height ? tps[0].height : tps[1].height) + 14;
      ensureSpace(rowH);
      _drawTableRow(
        canvas,
        cells: tps,
        colWidths: sumColWidths,
        left: margin,
        top: y,
        rowHeight: rowH,
        padH: 9,
        padV: 7,
        isRtl: isArabic,
        background: isHl ? const Color(0xFFECFDF5) : Colors.white,
      );
      y += rowH;
    }

    y += 18;

    // 3) Top Selling Products Section
    drawSectionHeading('report_top_products_section'.tr);
    if (report.topSellingProducts.isEmpty) {
      final emptyTp = _layoutText(
        'report_no_top_products'.tr,
        style: mutedStyle,
        maxWidth: contentWidth,
        textDirection: pageDir,
      );
      ensureSpace(emptyTp.height + 8);
      final x = isArabic ? (margin + contentWidth - emptyTp.width) : margin;
      emptyTp.paint(canvas, Offset(x, y));
      y += emptyTp.height + 12;
    } else {
      final topCols = <double>[
        contentWidth * 0.52,
        contentWidth * 0.18,
        contentWidth * 0.30,
      ];
      void drawTopHeader() {
        final hTexts = [
          'product_name_label'.tr,
          'qty_short'.tr,
          'report_revenue_col'.tr,
        ];
        final hTps = <TextPainter>[];
        var hHeight = 0.0;
        for (var i = 0; i < 3; i++) {
          final tp = _layoutText(
            hTexts[i],
            style: boldStyle.copyWith(fontSize: 10),
            maxWidth: topCols[i] - 16,
            textDirection: pageDir,
            textAlign: i == 1 ? TextAlign.center : TextAlign.start,
            maxLines: 1,
          );
          hTps.add(tp);
          if (tp.height > hHeight) hHeight = tp.height;
        }
        hHeight += 12;
        ensureSpace(hHeight);
        _drawTableRow(
          canvas,
          cells: hTps,
          colWidths: topCols,
          left: margin,
          top: y,
          rowHeight: hHeight,
          padH: 8,
          padV: 6,
          isRtl: isArabic,
          background: const Color(0xFFF1F5F9),
          centerColumns: const {1},
        );
        y += hHeight;
      }

      drawTopHeader();
      for (final item in report.topSellingProducts) {
        final texts = [
          item.productName,
          '${item.totalQuantity}',
          '${_fmt(item.totalRevenue)} $pdfCurrency',
        ];
        final tps = <TextPainter>[];
        var rowH = 0.0;
        for (var i = 0; i < 3; i++) {
          final tp = _layoutText(
            texts[i],
            style: i == 2 ? boldStyle.copyWith(fontSize: 10) : baseStyle.copyWith(fontSize: 10),
            maxWidth: topCols[i] - 16,
            textDirection: _textDirFor(texts[i], isArabic),
            textAlign: i == 1 ? TextAlign.center : TextAlign.start,
          );
          tps.add(tp);
          if (tp.height > rowH) rowH = tp.height;
        }
        rowH += 11;
        if (y + rowH > usableBottom) {
          canvas = startNewPage();
          drawTopHeader();
        }
        _drawTableRow(
          canvas,
          cells: tps,
          colWidths: topCols,
          left: margin,
          top: y,
          rowHeight: rowH,
          padH: 8,
          padV: 5.5,
          isRtl: isArabic,
          centerColumns: const {1},
        );
        y += rowH;
      }
    }

    y += 18;

    // 4) Expenses Summary Section
    drawSectionHeading('report_expenses_summary_section'.tr);
    if (report.expenseSummaries.isEmpty) {
      final emptyTp = _layoutText(
        'report_no_expenses'.tr,
        style: mutedStyle,
        maxWidth: contentWidth,
        textDirection: pageDir,
      );
      ensureSpace(emptyTp.height + 8);
      final x = isArabic ? (margin + contentWidth - emptyTp.width) : margin;
      emptyTp.paint(canvas, Offset(x, y));
      y += emptyTp.height + 12;
    } else {
      final expCols = <double>[
        contentWidth * 0.52,
        contentWidth * 0.18,
        contentWidth * 0.30,
      ];
      void drawExpHeader() {
        final hTexts = [
          'report_expense_item_col'.tr,
          'report_count_col'.tr,
          'amount_label'.tr,
        ];
        final hTps = <TextPainter>[];
        var hHeight = 0.0;
        for (var i = 0; i < 3; i++) {
          final tp = _layoutText(
            hTexts[i],
            style: boldStyle.copyWith(fontSize: 10),
            maxWidth: expCols[i] - 16,
            textDirection: pageDir,
            textAlign: i == 1 ? TextAlign.center : TextAlign.start,
            maxLines: 1,
          );
          hTps.add(tp);
          if (tp.height > hHeight) hHeight = tp.height;
        }
        hHeight += 12;
        ensureSpace(hHeight);
        _drawTableRow(
          canvas,
          cells: hTps,
          colWidths: expCols,
          left: margin,
          top: y,
          rowHeight: hHeight,
          padH: 8,
          padV: 6,
          isRtl: isArabic,
          background: const Color(0xFFF1F5F9),
          centerColumns: const {1},
        );
        y += hHeight;
      }

      drawExpHeader();
      for (final item in report.expenseSummaries) {
        final texts = [
          item.label,
          '${item.count}',
          '${_fmt(item.totalAmount)} $pdfCurrency',
        ];
        final tps = <TextPainter>[];
        var rowH = 0.0;
        for (var i = 0; i < 3; i++) {
          final tp = _layoutText(
            texts[i],
            style: i == 2 ? boldStyle.copyWith(fontSize: 10) : baseStyle.copyWith(fontSize: 10),
            maxWidth: expCols[i] - 16,
            textDirection: _textDirFor(texts[i], isArabic),
            textAlign: i == 1 ? TextAlign.center : TextAlign.start,
          );
          tps.add(tp);
          if (tp.height > rowH) rowH = tp.height;
        }
        rowH += 11;
        if (y + rowH > usableBottom) {
          canvas = startNewPage();
          drawExpHeader();
        }
        _drawTableRow(
          canvas,
          cells: tps,
          colWidths: expCols,
          left: margin,
          top: y,
          rowHeight: rowH,
          padH: 8,
          padV: 5.5,
          isRtl: isArabic,
          centerColumns: const {1},
        );
        y += rowH;
      }
    }

    // Paint page numbers on all pages and finalize PNGs
    final totalPages = pageRecorders.length;
    final pages = <RenderedPdfPage>[];
    for (var i = 0; i < totalPages; i++) {
      final (rec, c) = pageRecorders[i];
      final footerTp = _layoutText(
        '${'app_name'.tr}  •  ${i + 1} / $totalPages',
        style: mutedStyle.copyWith(fontSize: 9),
        maxWidth: contentWidth,
        textDirection: pageDir,
        textAlign: TextAlign.center,
      );
      footerTp.paint(
        c,
        Offset(
          margin + (contentWidth - footerTp.width) / 2,
          pageHeight - margin - footerTp.height,
        ),
      );

      final pngBytes = await _finalizeCanvasToPng(
        rec,
        widthPx: (pageWidth * scale).ceil(),
        heightPx: (pageHeight * scale).ceil(),
      );
      pages.add(
        RenderedPdfPage(
          pngBytes: pngBytes,
          widthPt: pageWidth,
          heightPt: pageHeight,
        ),
      );
    }

    return pages;
  }

  static void _drawDivider(
    Canvas canvas,
    double left,
    double y,
    double width,
  ) {
    canvas.drawLine(
      Offset(left, y),
      Offset(left + width, y),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 0.8,
    );
  }

  static void _paintKeyValueRow(
    Canvas canvas, {
    required TextPainter label,
    required TextPainter value,
    required double left,
    required double top,
    required double width,
    required bool isRtl,
  }) {
    if (isRtl) {
      label.paint(canvas, Offset(left + width - label.width, top));
      value.paint(canvas, Offset(left, top));
    } else {
      label.paint(canvas, Offset(left, top));
      value.paint(canvas, Offset(left + width - value.width, top));
    }
  }

  static void _drawTableRow(
    Canvas canvas, {
    required List<TextPainter> cells,
    required List<double> colWidths,
    required double left,
    required double top,
    required double rowHeight,
    required double padH,
    required double padV,
    required bool isRtl,
    Color background = Colors.white,
    Set<int> centerColumns = const {},
  }) {
    final totalW = colWidths.fold<double>(0, (s, w) => s + w);
    final rowRect = Rect.fromLTWH(left, top, totalW, rowHeight);

    canvas.drawRect(rowRect, Paint()..color = background);

    final borderPaint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65;
    canvas.drawRect(rowRect, borderPaint);

    // Draw column cells mirrored for RTL vs LTR
    var cursorX = isRtl ? left + totalW : left;
    for (var i = 0; i < cells.length; i++) {
      final colW = colWidths[i];
      final cellLeft = isRtl ? cursorX - colW : cursorX;

      if (i > 0) {
        final lineX = isRtl ? cursorX : cellLeft;
        canvas.drawLine(
          Offset(lineX, top),
          Offset(lineX, top + rowHeight),
          borderPaint,
        );
      }

      final tp = cells[i];
      final dy = top + (rowHeight - tp.height) / 2;
      double dx;
      if (centerColumns.contains(i)) {
        dx = cellLeft + (colW - tp.width) / 2;
      } else if (isRtl) {
        dx = cellLeft + colW - padH - tp.width;
      } else {
        dx = cellLeft + padH;
      }
      tp.paint(canvas, Offset(dx, dy));

      cursorX = isRtl ? cellLeft : cellLeft + colW;
    }
  }

  static Future<Uint8List> _finalizeCanvasToPng(
    ui.PictureRecorder recorder, {
    required int widthPx,
    required int heightPx,
  }) async {
    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(widthPx, heightPx);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null || byteData.lengthInBytes == 0) {
        throw StateError('Failed to encode rasterized PDF page to PNG');
      }
      return byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }
}
