import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../data/services/thermal_printer_service.dart';

class ThermalPrinterController extends GetxController {
  ThermalPrinterController({
    required this._service,
    required this._tokenStorage,
  });

  final ThermalPrinterService _service;
  final TokenStorageService _tokenStorage;

  final paperWidth = ThermalPaperWidth.mm58.obs;
  final savedPrinterName = ''.obs;
  final savedPrinterMac = ''.obs;
  final pairedDevices = <ThermalPrinterDevice>[].obs;
  final isScanning = false.obs;
  final isPrinting = false.obs;
  final statusNotice = ''.obs;

  bool get hasSavedPrinter => savedPrinterMac.value.trim().isNotEmpty;
  String get storeName => _tokenStorage.storeName ?? 'app_name'.tr;
  String get currency => _tokenStorage.currency;

  @override
  void onInit() {
    super.onInit();
    _loadSavedPreferences();
  }

  void _loadSavedPreferences() {
    paperWidth.value = _service.paperWidth;
    savedPrinterName.value = _service.savedPrinterName ?? '';
    savedPrinterMac.value = _service.savedPrinterMac ?? '';
  }

  Future<void> setPaperWidth(ThermalPaperWidth width) async {
    paperWidth.value = width;
    await _service.savePaperWidth(width);
  }

  Future<void> selectDefaultPrinter(ThermalPrinterDevice device) async {
    await _service.saveDefaultPrinter(device);
    savedPrinterName.value = device.name;
    savedPrinterMac.value = device.macAddress;
    _showSuccess('printer_saved_success'.trParams({'name': device.name}));
  }

  Future<void> clearDefaultPrinter() async {
    await _service.clearDefaultPrinter();
    savedPrinterName.value = '';
    savedPrinterMac.value = '';
  }

  Future<void> scanPairedPrinters() async {
    if (isScanning.value) return;
    isScanning.value = true;
    statusNotice.value = '';
    try {
      final permitted = await _service.ensureBluetoothPermissions();
      if (!permitted) {
        statusNotice.value = 'printer_permission_denied'.tr;
        return;
      }
      final enabled = await _service.isBluetoothEnabled();
      if (!enabled) {
        statusNotice.value = 'printer_bluetooth_off'.tr;
        return;
      }
      final devices = await _service.getPairedPrinters();
      pairedDevices.assignAll(devices);
      if (devices.isEmpty) {
        statusNotice.value = 'printer_no_paired_devices'.tr;
      }
    } finally {
      isScanning.value = false;
    }
  }

  Future<void> printTestReceipt() async {
    if (isPrinting.value) return;
    isPrinting.value = true;
    try {
      final status = await _service.printTestReceipt(
        storeName: storeName,
        currency: currency,
      );
      _handlePrintStatus(status, navigateOnMissing: false);
    } finally {
      isPrinting.value = false;
    }
  }

  Future<bool> printInvoice({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
  }) async {
    if (isPrinting.value) return false;
    isPrinting.value = true;
    try {
      final status = await _service.printInvoice(
        invoice: invoice,
        storeName: storeName,
        currency: currency,
      );
      _handlePrintStatus(status, navigateOnMissing: true);
      return status == ThermalPrintStatus.success;
    } finally {
      isPrinting.value = false;
    }
  }

  void _handlePrintStatus(
    ThermalPrintStatus status, {
    required bool navigateOnMissing,
  }) {
    switch (status) {
      case ThermalPrintStatus.success:
        _showSuccess('printer_print_success'.tr);
      case ThermalPrintStatus.noPrinterConfigured:
        _showError('printer_select_first_notice'.tr);
        if (navigateOnMissing) {
          Get.toNamed(AppRoutes.printer);
        }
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
    if (Get.testMode && Get.overlayContext == null) return;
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
    if (Get.testMode && Get.overlayContext == null) return;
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
