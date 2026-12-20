import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/financial_report_model.dart';

class ReportExcelService {
  ReportExcelService._();

  static String _fmtDateOnly(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

  /// Builds a real `.xlsx` workbook with 3 structured sheets:
  /// 1) Financial Summary
  /// 2) Top Selling Products
  /// 3) Expenses Summary
  static Uint8List buildReportExcel({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) {
    final excel = Excel.createExcel();
    final isArabic = Get.locale?.languageCode != 'en';

    final summarySheetName = isArabic ? 'الملخص المالي' : 'Financial Summary';
    final topProductsSheetName = isArabic
        ? 'أكثر المنتجات مبيعاً'
        : 'Top Products';
    final expensesSheetName = isArabic ? 'ملخص المصاريف' : 'Expenses Summary';

    // Rename default sheet to Financial Summary so there's no stray empty Sheet1.
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != summarySheetName) {
      excel.rename(defaultSheet, summarySheetName);
    }

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1E40AF'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );
    final highlightStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#DCFCE7'),
      fontColorHex: ExcelColor.fromHexString('#047857'),
    );

    // 1) Financial Summary Sheet
    final summarySheet = excel[summarySheetName];
    summarySheet.isRTL = isArabic;
    summarySheet.appendRow([
      TextCellValue('store_label'.tr),
      TextCellValue(storeName),
    ]);
    summarySheet.appendRow([
      TextCellValue('report_period_label'.tr),
      TextCellValue(
        '$periodLabel (${_fmtDateOnly(report.from)} - ${_fmtDateOnly(report.to)})',
      ),
    ]);
    summarySheet.appendRow([
      TextCellValue('currency_label'.tr),
      TextCellValue(currency),
    ]);
    summarySheet.appendRow([TextCellValue(''), TextCellValue('')]);

    summarySheet.appendRow([
      TextCellValue('report_excel_metric_col'.tr),
      TextCellValue('report_excel_value_col'.tr),
    ]);
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 4))
        .cellStyle = headerStyle;
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 4))
        .cellStyle = headerStyle;

    final metrics = <(String, CellValue, bool)>[
      ('report_total_sales'.tr, DoubleCellValue(report.totalSales), false),
      (
        'report_excel_invoices_count'.tr,
        IntCellValue(report.invoicesCount),
        false,
      ),
      ('report_cash_sales'.tr, DoubleCellValue(report.cashSales), false),
      ('report_credit_sales'.tr, DoubleCellValue(report.creditSales), false),
      (
        'report_sales_profit'.tr,
        DoubleCellValue(report.totalSalesProfit),
        false,
      ),
      (
        'report_operating_expenses'.tr,
        DoubleCellValue(report.totalExpenses),
        false,
      ),
      (
        'report_real_net_profit'.tr,
        DoubleCellValue(report.realNetProfit),
        true,
      ),
      (
        'report_period_purchases'.tr,
        DoubleCellValue(report.totalPurchases),
        false,
      ),
      (
        'report_unpaid_debts'.tr,
        DoubleCellValue(report.totalUnpaidDebts),
        false,
      ),
    ];

    var rowIdx = 5;
    for (final metric in metrics) {
      summarySheet.appendRow([TextCellValue(metric.$1), metric.$2]);
      if (metric.$3) {
        summarySheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIdx))
            .cellStyle = highlightStyle;
        summarySheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIdx))
            .cellStyle = highlightStyle;
      }
      rowIdx++;
    }

    // 2) Top Selling Products Sheet
    final topSheet = excel[topProductsSheetName];
    topSheet.isRTL = isArabic;
    topSheet.appendRow([
      TextCellValue('product_name_label'.tr),
      TextCellValue('qty_short'.tr),
      TextCellValue('${'report_revenue_col'.tr} ($currency)'),
    ]);
    for (var col = 0; col < 3; col++) {
      topSheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = headerStyle;
    }
    for (final item in report.topSellingProducts) {
      topSheet.appendRow([
        TextCellValue(item.productName),
        IntCellValue(item.totalQuantity),
        DoubleCellValue(item.totalRevenue),
      ]);
    }

    // 3) Expenses Summary Sheet
    final expensesSheet = excel[expensesSheetName];
    expensesSheet.isRTL = isArabic;
    expensesSheet.appendRow([
      TextCellValue('report_expense_item_col'.tr),
      TextCellValue('report_count_col'.tr),
      TextCellValue('${'amount_label'.tr} ($currency)'),
    ]);
    for (var col = 0; col < 3; col++) {
      expensesSheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = headerStyle;
    }
    for (final exp in report.expenseSummaries) {
      expensesSheet.appendRow([
        TextCellValue(exp.label),
        IntCellValue(exp.count),
        DoubleCellValue(exp.totalAmount),
      ]);
    }

    final encoded = excel.save();
    if (encoded == null) {
      throw StateError('Failed to encode Excel workbook');
    }
    return Uint8List.fromList(encoded);
  }

  static Future<void> shareReport({
    required FinancialReportModel report,
    required String storeName,
    required String currency,
    required String periodLabel,
  }) async {
    final bytes = buildReportExcel(
      report: report,
      storeName: storeName,
      currency: currency,
      periodLabel: periodLabel,
    );

    final fromTag =
        '${report.from.year}${report.from.month.toString().padLeft(2, '0')}${report.from.day.toString().padLeft(2, '0')}';
    final toTag =
        '${report.to.year}${report.to.month.toString().padLeft(2, '0')}${report.to.day.toString().padLeft(2, '0')}';
    final fileName = 'financial_report_${fromTag}_$toTag.xlsx';

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: '${'financial_reports_title'.tr} - $storeName',
      ),
    );
  }
}
