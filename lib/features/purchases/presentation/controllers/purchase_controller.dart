import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../products/data/datasources/product_local_source.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../data/models/purchase_model.dart';
import '../../data/repositories/purchase_repository.dart';

class PurchaseController extends GetxController {
  PurchaseController({
    required this._repository,
    required this._tokenStorage,
    this._network,
    this._productLocalSource,
  });

  final PurchaseRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService? _network;
  final ProductLocalSource? _productLocalSource;

  final purchases = <PurchaseModel>[].obs;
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

  ProductLocalSource? get _resolvedProductLocal =>
      _productLocalSource ??
      (Get.isRegistered<ProductLocalSource>()
          ? Get.find<ProductLocalSource>()
          : null);

  String get currency => _tokenStorage.currency;

  int get pendingCount => purchases.where((p) => p.isPendingSync).length;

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
    fetchPurchases();
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> applyDateRange(DateTimeRange? range) async {
    customDateRange.value = range;
    await fetchPurchases(showLoader: true);
  }

  Future<void> fetchPurchases({bool showLoader = true}) async {
    final range = customDateRange.value;
    final from = range != null
        ? DateTime(range.start.year, range.start.month, range.start.day)
        : null;
    final to = range != null
        ? DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59)
        : null;

    // Instant Offline-First local display
    final local = _repository.getLocalPurchases(from: from, to: to);
    purchases.assignAll(local);

    if (!_isOnline) {
      errorMessage.value = '';
      return;
    }

    final shouldShow = showLoader && purchases.isEmpty;
    if (shouldShow) isLoading.value = true;
    errorMessage.value = '';
    try {
      await _repository.syncPendingPurchases();
      final data = await _repository.getPurchases(from: from, to: to);
      purchases.assignAll(data);
    } on ApiFailure catch (failure) {
      if (purchases.isEmpty) errorMessage.value = failure.message;
    } catch (_) {
      if (purchases.isEmpty) errorMessage.value = 'err_unexpected'.tr;
    } finally {
      if (shouldShow) isLoading.value = false;
    }
  }

  Future<void> syncPending({bool showFeedback = false}) async {
    if (isSyncing.value || !_isOnline) return;
    isSyncing.value = true;
    try {
      final pushed = await _repository.syncPendingPurchases();
      await fetchPurchases(showLoader: false);
      if (pushed > 0 && Get.isRegistered<ProductController>()) {
        await Get.find<ProductController>().sync();
      }
      if (showFeedback) {
        _showSuccess('sync_success'.tr);
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addPurchase({
    required String supplierName,
    String? notes,
    required List<PurchaseItemModel> items,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      final result = await _repository.createPurchaseOfflineAware(
        supplierName: supplierName,
        notes: notes,
        items: items,
        isOnline: _isOnline,
        productLocalSource: _resolvedProductLocal,
      );
      await fetchPurchases(showLoader: false);

      if (Get.isRegistered<ProductController>()) {
        if (result.syncedWithServer) {
          await Get.find<ProductController>().sync();
        } else {
          await Get.find<ProductController>().fetchProducts(showLoader: false);
        }
      }
      if (result.syncedWithServer && Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }

      if (result.syncedWithServer) {
        _showSuccess('purchase_added_success'.tr);
      } else {
        _showInfo('purchase_saved_offline'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deletePurchase(PurchaseModel purchase) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.deletePurchaseOfflineAware(purchase);
      purchases.removeWhere(
        (p) =>
            (purchase.localId != null && p.localId == purchase.localId) ||
            p.id == purchase.id,
      );
      if (!purchase.isPendingSync && Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('purchase_deleted_success'.tr);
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
