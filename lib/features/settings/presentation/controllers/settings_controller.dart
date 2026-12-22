import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../categories/data/repositories/category_repository.dart';
import '../../../categories/presentation/controllers/category_controller.dart';
import '../../../customers/data/repositories/customer_repository.dart';
import '../../../dashboard/data/repositories/dashboard_repository.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../expenses/data/repositories/expense_repository.dart';
import '../../../invoices/data/repositories/invoice_repository.dart';
import '../../../invoices/presentation/controllers/invoice_controller.dart';
import '../../../products/data/repositories/product_repository.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../../purchases/data/repositories/purchase_repository.dart';
import '../../../shell/presentation/controllers/main_shell_controller.dart';
import '../../data/repositories/store_settings_repository.dart';

class SettingsController extends GetxController {
  SettingsController({
    required this._repository,
    required this._tokenStorage,
    required this._appSettings,
  });

  final StoreSettingsRepository _repository;
  final TokenStorageService _tokenStorage;
  final AppSettingsService _appSettings;

  final isSubmitting = false.obs;
  final isSyncingAll = false.obs;
  final storeNameObs = ''.obs;
  final currencyObs = ''.obs;
  final canSellOnCreditObs = false.obs;
  Worker? _sessionWorker;

  @override
  void onInit() {
    super.onInit();
    _syncFromTokenStorage();
    _sessionWorker = ever(_tokenStorage.sessionVersion, (_) {
      _syncFromTokenStorage();
    });
  }

  @override
  void onClose() {
    _sessionWorker?.dispose();
    super.onClose();
  }

  void _syncFromTokenStorage() {
    storeNameObs.value = _tokenStorage.storeName ?? 'app_name'.tr;
    currencyObs.value = _tokenStorage.currency;
    canSellOnCreditObs.value =
        _tokenStorage.isOwner || _tokenStorage.canSellOnCredit;
  }

  AppSettingsService get appSettings => _appSettings;

  bool get isOwner => _tokenStorage.isOwner;

  bool get canSellOnCredit => _tokenStorage.canSellOnCredit;

  String get displayRole => isOwner ? 'role_owner'.tr : 'role_cashier'.tr;

  String get userFullName =>
      _tokenStorage.userFullName ?? _tokenStorage.userEmail ?? '';

  String get userEmail => _tokenStorage.userEmail ?? '';

  Future<bool> updateStore({
    required String name,
    required String currency,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.updateStore(name: name, currency: currency);
      storeNameObs.value = name.trim();
      currencyObs.value = currency.trim();
      _showSuccess('store_updated_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _showSuccess('password_changed_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> syncAllNow() async {
    if (isSyncingAll.value) return;
    isSyncingAll.value = true;
    try {
      if (Get.isRegistered<MainShellController>()) {
        await Get.find<MainShellController>().refreshCurrentUserSilently();
      }
      if (!_tokenStorage.hasValidSession) return;
      if (Get.isRegistered<ProductController>()) {
        await Get.find<ProductController>().sync();
      }
      if (Get.isRegistered<CategoryController>()) {
        await Get.find<CategoryController>().sync();
      }
      if (Get.isRegistered<InvoiceController>()) {
        await Get.find<InvoiceController>().sync();
      }
      if (Get.isRegistered<PurchaseRepository>()) {
        await Get.find<PurchaseRepository>().syncPendingPurchases();
      }
      if (Get.isRegistered<ExpenseRepository>()) {
        await Get.find<ExpenseRepository>().syncPendingExpenses();
      }
      if (Get.isRegistered<DashboardController>() && isOwner) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('sync_success'.tr);
    } finally {
      isSyncingAll.value = false;
    }
  }

  Future<void> _clearAllStoreLocalDataKeepPreferences() async {
    if (Get.isRegistered<ProductRepository>()) {
      await Get.find<ProductRepository>().clearLocalData();
    }
    if (Get.isRegistered<CategoryRepository>()) {
      await Get.find<CategoryRepository>().clearLocalData();
    }
    if (Get.isRegistered<InvoiceRepository>()) {
      await Get.find<InvoiceRepository>().clearLocalData();
    }
    if (Get.isRegistered<DashboardRepository>()) {
      await Get.find<DashboardRepository>().clearCache();
    }
    if (Get.isRegistered<CustomerRepository>()) {
      await Get.find<CustomerRepository>().clearCache();
    } else {
      await CustomerRepository.clearStorageStatic();
    }
    if (Get.isRegistered<PurchaseRepository>()) {
      await Get.find<PurchaseRepository>().clearLocalData();
    }
    if (Get.isRegistered<ExpenseRepository>()) {
      await Get.find<ExpenseRepository>().clearLocalData();
    }
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().clearAll();
    }
    // Never touches app_settings_box — language & theme remain preserved!
    await _tokenStorage.clearSession();
  }

  Future<void> logout() async {
    await _clearAllStoreLocalDataKeepPreferences();
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Get.offAllNamed(AppRoutes.login);
  }

  Future<bool> deleteAccount({required String password}) async {
    if (!isOwner || isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.deleteAccount(password: password);
      await _clearAllStoreLocalDataKeepPreferences();
      if (Get.isSnackbarOpen) {
        Get.closeAllSnackbars();
      }
      final successMessage = 'account_deleted_success'.tr;
      Get.offAllNamed(AppRoutes.login);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 150), () {
          _showGlobalSuccess(successMessage);
        });
      });
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  static void _showGlobalSuccess(String message) {
    if (Get.overlayContext == null) return;
    Get.snackbar(
      'success_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.successColor,
      colorText: Colors.white,
    );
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
