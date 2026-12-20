import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../expenses/data/models/expense_model.dart';
import '../../../expenses/data/repositories/expense_repository.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../../invoices/data/repositories/invoice_repository.dart';
import '../../../purchases/data/models/purchase_model.dart';
import '../../../purchases/data/repositories/purchase_repository.dart';
import '../../data/models/financial_report_model.dart';
import '../../data/services/report_excel_service.dart';
import '../../data/services/report_pdf_service.dart';

class ReportController extends GetxController {
  ReportController({
    required this._invoiceRepository,
    required this._purchaseRepository,
    required this._expenseRepository,
    required this._tokenStorage,
    required this._network,
  });

  final InvoiceRepository _invoiceRepository;
  final PurchaseRepository _purchaseRepository;
  final ExpenseRepository _expenseRepository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final selectedPeriod = ReportPeriodFilter.thisMonth.obs;
  final customDateRange = Rxn<DateTimeRange>();
  final report = Rxn<FinancialReportModel>();
  final isLoading = false.obs;
  final isExportingPdf = false.obs;
  final isExportingExcel = false.obs;
  final isOfflineNotice = false.obs;
  final errorMessage = ''.obs;

  bool get isOwner => _tokenStorage.isOwner;
  String get storeName => _tokenStorage.storeName ?? 'app_name'.tr;
  String get currency => _tokenStorage.currency;

  DateTimeRange get activeDateRange {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (selectedPeriod.value) {
      case ReportPeriodFilter.today:
        return DateTimeRange(start: startOfToday, end: endOfToday);
      case ReportPeriodFilter.last7Days:
        return DateTimeRange(
          start: startOfToday.subtract(const Duration(days: 6)),
          end: endOfToday,
        );
      case ReportPeriodFilter.thisMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: endOfToday,
        );
      case ReportPeriodFilter.custom:
        final custom = customDateRange.value;
        if (custom != null) {
          return DateTimeRange(
            start: DateTime(
              custom.start.year,
              custom.start.month,
              custom.start.day,
            ),
            end: DateTime(
              custom.end.year,
              custom.end.month,
              custom.end.day,
              23,
              59,
              59,
            ),
          );
        }
        return DateTimeRange(
          start: DateTime(now.year, now.month, 1),
          end: endOfToday,
        );
    }
  }

  String get activePeriodLabel {
    switch (selectedPeriod.value) {
      case ReportPeriodFilter.today:
        return 'date_today'.tr;
      case ReportPeriodFilter.last7Days:
        return 'date_last7'.tr;
      case ReportPeriodFilter.thisMonth:
        return 'report_this_month'.tr;
      case ReportPeriodFilter.custom:
        final range = activeDateRange;
        return '${range.start.day}/${range.start.month}/${range.start.year} - ${range.end.day}/${range.end.month}/${range.end.year}';
    }
  }

  @override
  void onInit() {
    super.onInit();
    loadReport();
  }

  Future<void> selectPeriod(ReportPeriodFilter period) async {
    selectedPeriod.value = period;
    await loadReport();
  }

  Future<void> applyCustomDateRange(DateTimeRange range) async {
    customDateRange.value = range;
    selectedPeriod.value = ReportPeriodFilter.custom;
    await loadReport();
  }

  Future<void> loadReport({bool showLoader = true}) async {
    final range = activeDateRange;
    final from = range.start;
    final to = range.end;

    if (showLoader) isLoading.value = true;
    errorMessage.value = '';

    if (!_network.isOnline.value) {
      isOfflineNotice.value = true;
      try {
        final localInvoices = await _invoiceRepository.getLocalInvoices();
        final filteredInvoices = localInvoices.where((inv) {
          return !inv.createdAt.isBefore(from) && !inv.createdAt.isAfter(to);
        }).toList();

        report.value = FinancialReportModel.compute(
          from: from,
          to: to,
          invoices: filteredInvoices,
          purchases: const [],
          expenses: const [],
          fallbackExpenseLabel: 'report_general_expense'.tr,
        );
      } catch (_) {
        report.value = null;
        errorMessage.value = 'report_offline_empty'.tr;
      } finally {
        isLoading.value = false;
      }
      return;
    }

    isOfflineNotice.value = false;
    try {
      final results = await Future.wait<dynamic>([
        _invoiceRepository.fetchRemoteInvoices(from: from, to: to),
        _purchaseRepository.getPurchases(from: from, to: to),
        _expenseRepository.getExpenses(from: from, to: to),
      ]);

      final invoices = results[0] as List<InvoiceModel>;
      final purchases = results[1] as List<PurchaseModel>;
      final expenses = results[2] as List<ExpenseModel>;

      report.value = FinancialReportModel.compute(
        from: from,
        to: to,
        invoices: invoices,
        purchases: purchases,
        expenses: expenses,
        fallbackExpenseLabel: 'report_general_expense'.tr,
      );
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
    } catch (_) {
      errorMessage.value = 'err_unexpected'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> exportAndSharePdf() async {
    final current = report.value;
    if (current == null || isExportingPdf.value) return;

    isExportingPdf.value = true;
    try {
      await ReportPdfService.shareReport(
        report: current,
        storeName: storeName,
        currency: currency,
        periodLabel: activePeriodLabel,
      );
    } catch (_) {
      if (!(Get.testMode && Get.overlayContext == null)) {
        Get.snackbar(
          'warning_title'.tr,
          'report_pdf_export_failed'.tr,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.errorColor,
          colorText: Colors.white,
        );
      }
    } finally {
      isExportingPdf.value = false;
    }
  }

  Future<void> exportAndShareExcel() async {
    final current = report.value;
    if (current == null || isExportingExcel.value) return;

    isExportingExcel.value = true;
    try {
      await ReportExcelService.shareReport(
        report: current,
        storeName: storeName,
        currency: currency,
        periodLabel: activePeriodLabel,
      );
    } catch (_) {
      if (!(Get.testMode && Get.overlayContext == null)) {
        Get.snackbar(
          'warning_title'.tr,
          'report_excel_export_failed'.tr,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.errorColor,
          colorText: Colors.white,
        );
      }
    } finally {
      isExportingExcel.value = false;
    }
  }
}
