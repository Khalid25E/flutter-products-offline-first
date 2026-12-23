import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

class ProductController extends GetxController {
  ProductController({
    required this._productRepository,
    required this._tokenStorage,
    required this._network,
    this._notificationService,
  });

  final ProductRepository _productRepository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;
  final NotificationService? _notificationService;

  final products = <ProductModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final isSyncing = false.obs;
  final errorMessage = ''.obs;
  final pendingCount = 0.obs;

  static const int pageSize = 40;

  final searchQuery = ''.obs;
  final hasSearchText = false.obs;
  final visibleLimit = pageSize.obs;
  final selectedCategoryId = RxnInt();
  final lowStockOnly = false.obs;
  final expiringSoonOnly = false.obs;
  final searchController = TextEditingController();

  Worker? _networkWorker;
  Timer? _searchDebounce;

  NotificationService? get _notif =>
      _notificationService ??
      (Get.isRegistered<NotificationService>()
          ? Get.find<NotificationService>()
          : null);

  String get userEmail => _tokenStorage.userEmail ?? '';

  String get currency => _tokenStorage.currency;

  bool get isOwner => _tokenStorage.isOwner;

  bool get canManageProducts => _tokenStorage.canManageProducts;

  bool get canViewCostAndProfit => _tokenStorage.canViewCostAndProfit;

  bool get canDeleteProducts => _tokenStorage.isOwner;

  int get totalCount => products.length;

  int get syncedCount =>
      products.where((item) => item.syncStatus == SyncStatus.synced).length;

  bool get isOnline => _network.isOnline.value;

  List<ProductModel> get filteredProducts {
    final query = searchQuery.value.trim().toLowerCase();
    final catId = selectedCategoryId.value;
    final onlyLow = lowStockOnly.value;
    final onlyExpiring = expiringSoonOnly.value;

    return products.where((product) {
      if (onlyLow && !product.isLowStock) {
        return false;
      }
      if (onlyExpiring && !(product.isExpired || product.isExpiringSoon)) {
        return false;
      }
      if (catId != null && product.categoryId != catId) {
        return false;
      }
      if (query.isNotEmpty) {
        final nameMatch = product.name.toLowerCase().contains(query);
        final barcodeMatch =
            product.barcode?.toLowerCase().contains(query) ?? false;
        final categoryMatch =
            product.categoryName?.toLowerCase().contains(query) ?? false;
        return nameMatch || barcodeMatch || categoryMatch;
      }
      return true;
    }).toList();
  }

  List<ProductModel> get visibleProducts {
    final all = filteredProducts;
    final limit = visibleLimit.value;
    if (all.length <= limit) return all;
    return all.take(limit).toList();
  }

  bool get hasMoreProducts => filteredProducts.length > visibleLimit.value;

  void loadMoreProducts() {
    if (!hasMoreProducts) return;
    visibleLimit.value += pageSize;
  }

  @override
  void onInit() {
    super.onInit();
    _networkWorker = ever(_network.isOnline, (bool online) {
      if (online) {
        sync();
      }
    });
    fetchProducts();
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    _networkWorker?.dispose();
    searchController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    hasSearchText.value = value.isNotEmpty;
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      searchQuery.value = '';
      visibleLimit.value = pageSize;
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      searchQuery.value = value;
      visibleLimit.value = pageSize;
    });
  }

  void applyBarcodeSearch(String barcode) {
    _searchDebounce?.cancel();
    final cleaned = barcode.trim();
    searchController.text = cleaned;
    hasSearchText.value = cleaned.isNotEmpty;
    searchQuery.value = cleaned;
    visibleLimit.value = pageSize;
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchController.clear();
    hasSearchText.value = false;
    searchQuery.value = '';
    visibleLimit.value = pageSize;
  }

  void selectCategory(int? categoryId) {
    selectedCategoryId.value = categoryId;
    visibleLimit.value = pageSize;
  }

  void toggleLowStockOnly() {
    lowStockOnly.value = !lowStockOnly.value;
    visibleLimit.value = pageSize;
  }

  void toggleExpiringSoonOnly() {
    expiringSoonOnly.value = !expiringSoonOnly.value;
    visibleLimit.value = pageSize;
  }

  Future<void> _refreshFromLocal() async {
    final visible = await _productRepository.getVisibleLocalProducts();
    final pending = await _productRepository.getPendingLocalProducts();
    products.assignAll(visible);
    pendingCount.value = pending.length;

    final notif = _notif;
    if (notif != null &&
        notif.notifications.any((n) => n.type == AppNotificationType.lowStock)) {
      for (final product in visible) {
        if (!product.isLowStock) {
          await notif.resolveLowStockAlert(
            productName: product.name,
            productKey: product.localId,
          );
        }
      }
    }
  }

  Future<void> fetchProducts({bool showLoader = true}) async {
    errorMessage.value = '';

    await _refreshFromLocal();

    final shouldShowFullLoader = showLoader && products.isEmpty;
    if (shouldShowFullLoader) {
      isLoading.value = true;
    }

    try {
      if (_network.isOnline.value) {
        await sync();
      }
    } finally {
      if (shouldShowFullLoader) {
        isLoading.value = false;
      }
    }
  }

  Future<void> sync({bool showFeedback = false}) async {
    if (isSyncing.value ||
        !_network.isOnline.value ||
        !_tokenStorage.hasValidSession) {
      if (showFeedback && !_network.isOnline.value) {
        _showInfoSnackbar('sync_offline_notice'.tr);
      }
      return;
    }

    isSyncing.value = true;
    errorMessage.value = '';

    try {
      final syncResult = await _productRepository.sync();
      await _refreshFromLocal();
      if (syncResult.pushedCount > 0) {
        await _notif?.notifySyncComplete(
          syncedChangesCount: syncResult.pushedCount,
        );
      }
      if (showFeedback) {
        _showSuccessSnackbar('sync_success'.tr);
      }
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      if (products.isEmpty) {
        errorMessage.value = failure.message;
      } else if (showFeedback) {
        _showErrorSnackbar(failure.message);
      }
    } catch (_) {
      await _refreshFromLocal();
      final fallback = 'sync_failed'.tr;
      if (products.isEmpty) {
        errorMessage.value = fallback;
      } else if (showFeedback) {
        _showErrorSnackbar(fallback);
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addProduct(
    String name,
    double price, {
    double costPrice = 0.0,
    int stockQuantity = 0,
    int minStockAlert = 5,
    String? barcode,
    DateTime? expiryDate,
    String? unitName,
    String? secondaryUnitName,
    int? secondaryUnitFactor,
    double? secondaryUnitPrice,
    int? categoryId,
    String? categoryName,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final result = await _productRepository.addProduct(
        name: name,
        price: price,
        costPrice: costPrice,
        stockQuantity: stockQuantity,
        minStockAlert: minStockAlert,
        barcode: barcode,
        expiryDate: expiryDate,
        unitName: unitName,
        secondaryUnitName: secondaryUnitName,
        secondaryUnitFactor: secondaryUnitFactor,
        secondaryUnitPrice: secondaryUnitPrice,
        categoryId: categoryId,
        categoryName: categoryName,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();

      if (stockQuantity <= minStockAlert) {
        await _notif?.notifyLowStock(
          productName: name.trim(),
          stockQuantity: stockQuantity,
          productKey: result.product?.localId,
        );
      }

      if (result.syncedWithServer) {
        _showSuccessSnackbar('product_added_success'.tr);
      } else {
        _showInfoSnackbar('product_added_local'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('product_add_failed'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> editProduct(
    ProductModel product,
    String newName,
    double newPrice, {
    double? newCostPrice,
    int? newStockQuantity,
    int? newMinStockAlert,
    String? newBarcode,
    bool updateBarcode = false,
    DateTime? newExpiryDate,
    bool updateExpiryDate = false,
    String? newUnitName,
    bool updateUnitName = false,
    String? newSecondaryUnitName,
    int? newSecondaryUnitFactor,
    double? newSecondaryUnitPrice,
    bool updateSecondaryUnit = false,
    int? newCategoryId,
    String? newCategoryName,
    bool updateCategory = false,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final result = await _productRepository.editProduct(
        product: product,
        newName: newName,
        newPrice: newPrice,
        newCostPrice: newCostPrice,
        newStockQuantity: newStockQuantity,
        newMinStockAlert: newMinStockAlert,
        newBarcode: newBarcode,
        updateBarcode: updateBarcode,
        newExpiryDate: newExpiryDate,
        updateExpiryDate: updateExpiryDate,
        newUnitName: newUnitName,
        updateUnitName: updateUnitName,
        newSecondaryUnitName: newSecondaryUnitName,
        newSecondaryUnitFactor: newSecondaryUnitFactor,
        newSecondaryUnitPrice: newSecondaryUnitPrice,
        updateSecondaryUnit: updateSecondaryUnit,
        newCategoryId: newCategoryId,
        newCategoryName: newCategoryName,
        updateCategory: updateCategory,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();

      final effectiveQty = newStockQuantity ?? product.stockQuantity;
      final effectiveAlert = newMinStockAlert ?? product.minStockAlert;
      if (effectiveQty <= effectiveAlert) {
        await _notif?.notifyLowStock(
          productName: newName.trim(),
          stockQuantity: effectiveQty,
          productKey: product.localId,
        );
      } else {
        await _notif?.resolveLowStockAlert(
          productName: newName.trim(),
          productKey: product.localId,
        );
      }

      if (result.syncedWithServer) {
        _showSuccessSnackbar('product_updated_success'.tr);
      } else {
        _showInfoSnackbar('product_updated_local'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('product_update_failed'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteLocallyOnly(ProductModel product) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      await _productRepository.deleteLocallyOnly(product);
      await _refreshFromLocal();
      _showSuccessSnackbar('product_removed_local'.tr);
      return true;
    } catch (_) {
      _showErrorSnackbar('product_remove_local_failed'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deletePermanently(ProductModel product) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final result = await _productRepository.deletePermanently(
        product: product,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();

      if (result.syncedWithServer) {
        _showSuccessSnackbar('product_deleted_permanent'.tr);
      } else {
        _showInfoSnackbar('product_deleted_pending'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('product_delete_failed'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> logout() async {
    await _productRepository.clearLocalData();
    await _tokenStorage.clearSession();
    products.clear();
    pendingCount.value = 0;
    if (Get.isSnackbarOpen) {
      Get.closeAllSnackbars();
    }
    Get.offAllNamed(AppRoutes.login);
  }

  void _showSuccessSnackbar(String message) {
    Get.snackbar(
      'success_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.successColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  void _showInfoSnackbar(String message) {
    Get.snackbar(
      'saved_locally_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.primaryColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  void _showErrorSnackbar(String message) {
    Get.snackbar(
      'warning_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.errorColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }
}
