import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../categories/data/repositories/category_repository.dart';
import '../../../customers/data/repositories/customer_repository.dart';
import '../../../dashboard/data/repositories/dashboard_repository.dart';
import '../../../expenses/data/repositories/expense_repository.dart';
import '../../../invoices/data/repositories/invoice_repository.dart';
import '../../../products/data/repositories/product_repository.dart';
import '../../../purchases/data/repositories/purchase_repository.dart';

class MainShellController extends GetxController with WidgetsBindingObserver {
  MainShellController({
    required this._tokenStorage,
    required this._settings,
    required this._productRepository,
    this._authRepository,
    this._network,
  });

  final TokenStorageService _tokenStorage;
  final AppSettingsService _settings;
  final ProductRepository _productRepository;
  final AuthRepository? _authRepository;
  final NetworkService? _network;

  final currentIndex = 0.obs;
  bool _isRefreshingUser = false;
  Worker? _networkWorker;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (_network != null) {
      _networkWorker = ever(_network.isOnline, (bool online) {
        if (online) {
          _syncPendingPurchasesAndExpensesSilently();
        }
      });
    }
    refreshCurrentUserSilently();
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  Future<void> _syncPendingPurchasesAndExpensesSilently() async {
    if (!_tokenStorage.hasValidSession || !isOwner) return;
    try {
      if (Get.isRegistered<PurchaseRepository>()) {
        await Get.find<PurchaseRepository>().syncPendingPurchases();
      }
      if (Get.isRegistered<ExpenseRepository>()) {
        await Get.find<ExpenseRepository>().syncPendingExpenses();
      }
    } catch (_) {
      // Ignore background sync failures silently.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshCurrentUserSilently();
    }
  }

  Future<void> refreshCurrentUserSilently() async {
    final authRepo = _authRepository;
    if (authRepo == null || _isRefreshingUser || !_tokenStorage.hasValidSession) {
      return;
    }
    final isOnline = _network?.isOnline.value ?? true;
    if (!isOnline) return;

    _isRefreshingUser = true;
    try {
      await authRepo.refreshCurrentUser();
    } on ApiFailure catch (failure) {
      if (failure.isAccountDisabled) {
        await _handleDisabledAccount(failure.message);
      }
      // Transient errors are ignored silently during background refresh.
    } catch (_) {
      // Ignore unexpected silent refresh failures.
    } finally {
      _isRefreshingUser = false;
    }
  }

  Future<void> _handleDisabledAccount(String message) async {
    await _productRepository.clearLocalData();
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
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().clearAll();
    }
    // Never touches app_settings_box (theme & language remain preserved).
    await _tokenStorage.clearSession();
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Get.offAllNamed(AppRoutes.login);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (Get.overlayContext == null) return;
        Get.snackbar(
          'warning_title'.tr,
          message,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.errorColor,
          colorText: Colors.white,
        );
      });
    });
  }

  bool get isOwner => _tokenStorage.isOwner;

  bool get isCashier => _tokenStorage.isCashier;

  String get userRole => _tokenStorage.userRole;

  String get displayRole => isOwner ? 'role_owner'.tr : 'role_cashier'.tr;

  String get userFullName {
    final name = _tokenStorage.userFullName;
    if (name != null && name.isNotEmpty) return name;
    return _tokenStorage.userEmail ?? '';
  }

  String get userEmail => _tokenStorage.userEmail ?? '';

  String get storeName {
    final store = _tokenStorage.storeName;
    if (store != null && store.isNotEmpty) return store;
    return 'app_name'.tr;
  }

  String get currency => _tokenStorage.currency;

  AppSettingsService get settings => _settings;

  void changeTab(int index) {
    final maxIndex = isOwner ? 3 : 2;
    if (index < 0 || index > maxIndex) return;
    currentIndex.value = index;
  }

  Future<void> logout() async {
    await _productRepository.clearLocalData();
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
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().clearAll();
    }
    await _tokenStorage.clearSession();
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Get.offAllNamed(AppRoutes.login);
  }
}
