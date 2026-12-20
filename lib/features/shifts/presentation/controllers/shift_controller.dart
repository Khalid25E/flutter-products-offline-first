import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/shift_model.dart';
import '../../data/repositories/shift_repository.dart';

class ShiftController extends GetxController {
  ShiftController({
    required this._repository,
    required this._tokenStorage,
    required this._network,
  });

  final ShiftRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final currentShift = Rxn<CashShiftModel>();
  final shiftsHistory = <CashShiftModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;
  final customDateRange = Rxn<DateTimeRange>();

  bool get isOwner => _tokenStorage.isOwner;
  String get currency => _tokenStorage.currency;

  List<CashShiftModel> get closedShifts =>
      shiftsHistory.where((s) => !s.isOpen).toList();

  @override
  void onInit() {
    super.onInit();
    loadShifts();
  }

  Future<void> applyDateRange(DateTimeRange? range) async {
    customDateRange.value = range;
    await loadShifts(showLoader: true);
  }

  Future<void> loadShifts({bool showLoader = true}) async {
    if (!_network.isOnline.value) {
      errorMessage.value = 'shifts_offline_notice'.tr;
      return;
    }

    if (showLoader) isLoading.value = true;
    errorMessage.value = '';
    try {
      final range = customDateRange.value;
      final from = range != null
          ? DateTime(range.start.year, range.start.month, range.start.day)
          : null;
      final to = range != null
          ? DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59)
          : null;

      final results = await Future.wait<dynamic>([
        _repository.getCurrentShift(),
        _repository.getShiftsHistory(from: from, to: to),
      ]);

      currentShift.value = results[0] as CashShiftModel?;
      shiftsHistory.assignAll(results[1] as List<CashShiftModel>);
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
    } catch (_) {
      errorMessage.value = 'err_unexpected'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> openShift({
    required double openingBalance,
    String? notes,
  }) async {
    if (isSubmitting.value) return false;
    if (!_network.isOnline.value) {
      _showError('shifts_offline_notice'.tr);
      return false;
    }
    if (openingBalance < 0) {
      _showError('val_opening_balance_invalid'.tr);
      return false;
    }

    isSubmitting.value = true;
    try {
      final opened = await _repository.openShift(
        openingBalance: openingBalance,
        notes: notes,
      );
      currentShift.value = opened;
      await loadShifts(showLoader: false);
      _showSuccess('shift_opened_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<CashShiftModel?> closeCurrentShift({
    required double actualCash,
    String? notes,
  }) async {
    final active = currentShift.value;
    if (active == null || isSubmitting.value) return null;
    if (!_network.isOnline.value) {
      _showError('shifts_offline_notice'.tr);
      return null;
    }
    if (actualCash < 0) {
      _showError('val_actual_cash_invalid'.tr);
      return null;
    }

    isSubmitting.value = true;
    try {
      final closed = await _repository.closeShift(
        shiftId: active.id,
        actualCash: actualCash,
        notes: notes,
      );
      currentShift.value = null;
      await loadShifts(showLoader: false);
      _showSuccess('shift_closed_success'.tr);
      return closed;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return null;
    } finally {
      isSubmitting.value = false;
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
