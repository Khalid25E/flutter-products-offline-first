import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/invoice_pdf_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../printer/data/services/thermal_printer_service.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../data/models/invoice_model.dart';
import '../../data/repositories/invoice_repository.dart';

enum InvoiceFilter { all, unpaidDebts, cash, credit }

enum InvoiceDateFilter { all, today, last7Days, custom }

class InvoiceController extends GetxController {
  InvoiceController({
    required this._repository,
    required this._tokenStorage,
    required this._network,
  });

  final InvoiceRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final invoices = <InvoiceModel>[].obs;
  final isLoading = false.obs;
  final isSyncing = false.obs;
  final isUpdating = false.obs;
  final isSharingPdf = false.obs;
  final selectedFilter = InvoiceFilter.all.obs;
  final selectedDateFilter = InvoiceDateFilter.all.obs;
  final customDateRange = Rxn<DateTimeRange>();

  Worker? _networkWorker;

  bool get isOwner => _tokenStorage.isOwner;

  bool get canViewCostAndProfit => _tokenStorage.canViewCostAndProfit;

  bool get canSellOnCredit => _tokenStorage.canSellOnCredit;

  String get currency => _tokenStorage.currency;

  String get storeName => _tokenStorage.storeName ?? 'app_name'.tr;

  int get unpaidDebtsCount => invoices.where((inv) => !inv.isPaid).length;

  double get totalUnpaidDebts => invoices
      .where((inv) => !inv.isPaid)
      .fold<double>(0.0, (sum, inv) => sum + inv.remainingAmount);

  List<InvoiceModel> get filteredInvoices {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final sevenDaysAgo = startOfToday.subtract(const Duration(days: 6));

    return invoices.where((invoice) {
      switch (selectedFilter.value) {
        case InvoiceFilter.all:
          break;
        case InvoiceFilter.unpaidDebts:
          if (invoice.isPaid) return false;
        case InvoiceFilter.cash:
          if (invoice.isCredit) return false;
        case InvoiceFilter.credit:
          if (!invoice.isCredit) return false;
      }

      switch (selectedDateFilter.value) {
        case InvoiceDateFilter.all:
          break;
        case InvoiceDateFilter.today:
          if (invoice.createdAt.isBefore(startOfToday)) return false;
        case InvoiceDateFilter.last7Days:
          if (invoice.createdAt.isBefore(sevenDaysAgo)) return false;
        case InvoiceDateFilter.custom:
          final range = customDateRange.value;
          if (range != null) {
            final rangeStart = DateTime(
              range.start.year,
              range.start.month,
              range.start.day,
            );
            final rangeEnd = DateTime(
              range.end.year,
              range.end.month,
              range.end.day,
              23,
              59,
              59,
              999,
            );
            if (invoice.createdAt.isBefore(rangeStart) ||
                invoice.createdAt.isAfter(rangeEnd)) {
              return false;
            }
          }
      }

      return true;
    }).toList();
  }

  Future<void> selectDateFilter(InvoiceDateFilter filter) async {
    selectedDateFilter.value = filter;
    if (filter != InvoiceDateFilter.custom) {
      customDateRange.value = null;
      await fetchInvoices(showLoader: false);
    }
  }

  Future<void> applyCustomDateRange(DateTimeRange range) async {
    customDateRange.value = range;
    selectedDateFilter.value = InvoiceDateFilter.custom;

    if (!_network.isOnline.value || !_tokenStorage.hasValidSession) {
      return;
    }

    isLoading.value = true;
    try {
      final from = DateTime(
        range.start.year,
        range.start.month,
        range.start.day,
      );
      final to = DateTime(
        range.end.year,
        range.end.month,
        range.end.day,
        23,
        59,
        59,
      );
      final remote = await _repository.fetchRemoteInvoices(from: from, to: to);
      final pending = await _repository.getPendingLocalInvoices();
      final combined = <InvoiceModel>[...pending, ...remote];
      combined.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      invoices.assignAll(combined);
    } on ApiFailure catch (failure) {
      _showError(failure.message);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    _networkWorker = ever(_network.isOnline, (bool online) {
      if (online) {
        sync();
      }
    });
    fetchInvoices();
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> refreshFromLocal() async {
    final local = await _repository.getLocalInvoices();
    invoices.assignAll(local);
  }

  Future<void> fetchInvoices({bool showLoader = true}) async {
    await refreshFromLocal();
    final shouldShow = showLoader && invoices.isEmpty;
    if (shouldShow) isLoading.value = true;
    try {
      if (_network.isOnline.value) {
        await sync();
      }
    } finally {
      if (shouldShow) isLoading.value = false;
    }
  }

  Future<void> sync({bool showFeedback = false}) async {
    if (isSyncing.value ||
        !_network.isOnline.value ||
        !_tokenStorage.hasValidSession) {
      return;
    }

    isSyncing.value = true;
    try {
      final result = await _repository.sync();
      invoices.assignAll(result.invoices);
      if (result.pushedCount > 0 && Get.isRegistered<NotificationService>()) {
        await Get.find<NotificationService>().notifySyncComplete(
          syncedChangesCount: result.pushedCount,
        );
      }
      if (showFeedback) {
        _showSuccess('invoices_synced_success'.tr);
      }
    } on ApiFailure catch (failure) {
      await refreshFromLocal();
      if (showFeedback) _showError(failure.message);
    } catch (_) {
      await refreshFromLocal();
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> markAsPaid(InvoiceModel invoice) async {
    if (isUpdating.value || invoice.isPaid) return false;
    isUpdating.value = true;
    try {
      await _repository.markInvoiceAsPaid(invoice);
      await refreshFromLocal();
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('invoice_marked_paid_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } catch (_) {
      _showError('err_unexpected'.tr);
      return false;
    } finally {
      isUpdating.value = false;
    }
  }

  Future<bool> returnItems({
    required InvoiceModel invoice,
    required Map<int, int> itemQuantities,
    String? reason,
  }) async {
    final serverId = invoice.serverId;
    if (!isOwner || serverId == null || isUpdating.value) return false;
    if (!_network.isOnline.value) {
      _showError('sync_offline_notice'.tr);
      return false;
    }

    final payloadItems = itemQuantities.entries
        .where((e) => e.value > 0)
        .map((e) => {'invoiceItemId': e.key, 'quantity': e.value})
        .toList();
    if (payloadItems.isEmpty) {
      _showError('return_select_items_error'.tr);
      return false;
    }

    isUpdating.value = true;
    try {
      final updated = await _repository.returnInvoiceItems(
        invoiceId: serverId,
        items: payloadItems,
        reason: reason,
      );
      if (updated != null) {
        await refreshFromLocal();
      } else {
        await sync();
      }
      if (Get.isRegistered<ProductController>()) {
        await Get.find<ProductController>().sync();
      }
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('invoice_return_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } catch (_) {
      _showError('err_unexpected'.tr);
      return false;
    } finally {
      isUpdating.value = false;
    }
  }

  Future<void> shareInvoicePdf(InvoiceModel invoice) async {
    if (isSharingPdf.value) return;
    isSharingPdf.value = true;
    try {
      await InvoicePdfService.shareReceipt(
        invoice: invoice,
        storeName: storeName,
        currency: currency,
      );
    } catch (_) {
      _showError('pdf_share_failed'.tr);
    } finally {
      isSharingPdf.value = false;
    }
  }

  Future<void> printInvoiceThermally(InvoiceModel invoice) async {
    final service = Get.isRegistered<ThermalPrinterService>()
        ? Get.find<ThermalPrinterService>()
        : Get.put<ThermalPrinterService>(
            ThermalPrinterService(),
            permanent: true,
          );
    final status = await service.printInvoice(
      invoice: invoice,
      storeName: storeName,
      currency: currency,
    );
    switch (status) {
      case ThermalPrintStatus.success:
        _showSuccess('printer_print_success'.tr);
      case ThermalPrintStatus.noPrinterConfigured:
        _showError('printer_select_first_notice'.tr);
        Get.toNamed(AppRoutes.printer);
      case ThermalPrintStatus.permissionDenied:
        _showError('printer_permission_denied'.tr);
      case ThermalPrintStatus.bluetoothDisabled:
        _showError('printer_bluetooth_off'.tr);
      case ThermalPrintStatus.connectionFailed:
        _showError('printer_connection_failed'.tr);
      case ThermalPrintStatus.printFailed:
        _showError('printer_print_failed'.tr);
    }
  }

  void _showSuccess(String message) {
    Get.snackbar(
      'success_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.successColor,
      colorText: Colors.white,
    );
  }

  void _showError(String message) {
    Get.snackbar(
      'warning_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.errorColor,
      colorText: Colors.white,
    );
  }
}
