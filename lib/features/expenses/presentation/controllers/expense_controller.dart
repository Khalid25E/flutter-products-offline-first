import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

class ExpenseController extends GetxController {
  ExpenseController({
    required this._repository,
    required this._tokenStorage,
  });

  final ExpenseRepository _repository;
  final TokenStorageService _tokenStorage;

  final expenses = <ExpenseModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  String get currency => _tokenStorage.currency;

  double get totalExpenses =>
      expenses.fold<double>(0.0, (sum, item) => sum + item.amount);

  @override
  void onInit() {
    super.onInit();
    fetchExpenses();
  }

  Future<void> fetchExpenses({bool showLoader = true}) async {
    if (showLoader) isLoading.value = true;
    errorMessage.value = '';
    try {
      final list = await _repository.getExpenses();
      expenses.assignAll(list);
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
    } catch (_) {
      errorMessage.value = 'err_unexpected'.tr;
    } finally {
      if (showLoader) isLoading.value = false;
    }
  }

  Future<bool> addExpense({
    required String title,
    String? category,
    required double amount,
    String? notes,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.createExpense(
        title: title,
        category: category,
        amount: amount,
        notes: notes,
      );
      await fetchExpenses(showLoader: false);
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      Get.snackbar(
        'success_title'.tr,
        'expense_added_success'.tr,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.successColor,
        colorText: Colors.white,
      );
      return true;
    } on ApiFailure catch (failure) {
      Get.snackbar(
        'warning_title'.tr,
        failure.message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.errorColor,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteExpense(int id) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.deleteExpense(id);
      expenses.removeWhere((e) => e.id == id);
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      Get.snackbar(
        'success_title'.tr,
        'expense_deleted_success'.tr,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.successColor,
        colorText: Colors.white,
      );
      return true;
    } on ApiFailure catch (failure) {
      Get.snackbar(
        'warning_title'.tr,
        failure.message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.errorColor,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }
}
