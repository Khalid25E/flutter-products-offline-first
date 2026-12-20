import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../data/models/purchase_model.dart';
import '../../data/repositories/purchase_repository.dart';

class PurchaseController extends GetxController {
  PurchaseController({
    required this._repository,
    required this._tokenStorage,
  });

  final PurchaseRepository _repository;
  final TokenStorageService _tokenStorage;

  final purchases = <PurchaseModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;
  final customDateRange = Rxn<DateTimeRange>();

  String get currency => _tokenStorage.currency;

  @override
  void onInit() {
    super.onInit();
    fetchPurchases();
  }

  Future<void> applyDateRange(DateTimeRange? range) async {
    customDateRange.value = range;
    await fetchPurchases(showLoader: true);
  }

  Future<void> fetchPurchases({bool showLoader = true}) async {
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
      final data = await _repository.getPurchases(from: from, to: to);
      purchases.assignAll(data);
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
    } catch (_) {
      errorMessage.value = 'err_unexpected'.tr;
    } finally {
      if (showLoader) isLoading.value = false;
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
      await _repository.createPurchase(
        supplierName: supplierName,
        notes: notes,
        items: items,
      );
      await fetchPurchases(showLoader: false);

      // Sync products & dashboard so increased stock appears immediately.
      if (Get.isRegistered<ProductController>()) {
        await Get.find<ProductController>().sync();
      }
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }

      Get.snackbar(
        'success_title'.tr,
        'purchase_added_success'.tr,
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

  Future<bool> deletePurchase(int id) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.deletePurchase(id);
      purchases.removeWhere((p) => p.id == id);
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      Get.snackbar(
        'success_title'.tr,
        'purchase_deleted_success'.tr,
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
