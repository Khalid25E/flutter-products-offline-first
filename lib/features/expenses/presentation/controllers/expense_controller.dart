import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

class ExpenseController extends GetxController {
  ExpenseController({
    required this._repository,
    required this._tokenStorage,
    this._network,
  });

  final ExpenseRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService? _network;

  final expenses = <ExpenseModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final isSyncing = false.obs;
  final errorMessage = ''.obs;
  final customDateRange = Rxn<DateTimeRange>();

  Worker? _networkWorker;

  bool get _isOnline =>
      _network?.isOnline.value ??
      (Get.isRegistered<NetworkService>()
          ? Get.find<NetworkService>().isOnline.value
          : true);

  String get currency => _tokenStorage.currency;

  double get totalExpenses =>
      expenses.fold<double>(0.0, (sum, item) => sum + item.amount);

  int get pendingCount => expenses.where((e) => e.isPendingSync).length;

  @override
  void onInit() {
    super.onInit();
    final net =
        _network ??
        (Get.isRegistered<NetworkService>()
            ? Get.find<NetworkService>()
            : null);
    if (net != null) {
      _networkWorker = ever(net.isOnline, (bool online) {
        if (online) {
          syncPending();
        }
      });
    }
    fetchExpenses();
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> applyDateRange(DateTimeRange? range) async {
    customDateRange.value = range;
    await fetchExpenses(showLoader: true);
  }

  Future<void> fetchExpenses({bool showLoader = true}) async {
    final range = customDateRange.value;
    final from = range != null
        ? DateTime(range.start.year, range.start.month, range.start.day)
        : null;
    final to = range != null
        ? DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59)
        : null;

    // Instant Offline-First local display
    final local = _repository.getLocalExpenses(from: from, to: to);
    expenses.assignAll(local);

    if (!_isOnline) {
      errorMessage.value = '';
      return;
    }

    final shouldShow = showLoader && expenses.isEmpty;
    if (shouldShow) isLoading.value = true;
    errorMessage.value = '';
    try {
      await _repository.syncPendingExpenses();
      final list = await _repository.getExpenses(from: from, to: to);
      expenses.assignAll(list);
    } on ApiFailure catch (failure) {
      if (expenses.isEmpty) errorMessage.value = failure.message;
    } catch (_) {
      if (expenses.isEmpty) errorMessage.value = 'err_unexpected'.tr;
    } finally {
      if (shouldShow) isLoading.value = false;
    }
  }

  Future<void> syncPending({bool showFeedback = false}) async {
    if (isSyncing.value || !_isOnline) return;
    isSyncing.value = true;
    try {
      await _repository.syncPendingExpenses();
      await fetchExpenses(showLoader: false);
      if (showFeedback) {
        _showSuccess('sync_success'.tr);
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addExpense({
    required String title,
    String? category,
    required double amount,
    String? notes,
  }) async {
    if (isSubmitting.value) return false;
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      _showError('val_expense_title_required'.tr);
      return false;
    }
    if (amount <= 0) {
      _showError('val_amount_invalid'.tr);
      return false;
    }

    final resolvedCategory = (category != null && category.trim().isNotEmpty)
        ? category.trim()
        : 'عام';
    final cleanedNotes = (notes != null && notes.trim().isNotEmpty)
        ? notes.trim()
        : null;

    isSubmitting.value = true;
    try {
      final result = await _repository.createExpenseOfflineAware(
        title: trimmedTitle,
        category: resolvedCategory,
        amount: amount,
        notes: cleanedNotes,
        isOnline: _isOnline,
      );
      await fetchExpenses(showLoader: false);
      if (result.syncedWithServer && Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      if (result.syncedWithServer) {
        _showSuccess('expense_added_success'.tr);
      } else {
        _showInfo('expense_saved_offline'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteExpense(ExpenseModel expense) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.deleteExpenseOfflineAware(expense);
      expenses.removeWhere(
        (e) =>
            (expense.localId != null && e.localId == expense.localId) ||
            e.id == expense.id,
      );
      if (!expense.isPendingSync && Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('expense_deleted_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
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

  void _showInfo(String message) {
    if (Get.testMode && Get.overlayContext == null) return;
    Get.snackbar(
      'saved_locally_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.primaryColor,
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
