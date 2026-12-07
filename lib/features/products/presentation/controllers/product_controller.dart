import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

class ProductController extends GetxController {
  ProductController({
    required this._productRepository,
    required this._tokenStorage,
    required this._network,
  });

  final ProductRepository _productRepository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final products = <ProductModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final isSyncing = false.obs;
  final errorMessage = ''.obs;
  final pendingCount = 0.obs;

  Worker? _networkWorker;

  String get userEmail => _tokenStorage.userEmail ?? '';

  int get totalCount => products.length;

  int get syncedCount =>
      products.where((item) => item.syncStatus == SyncStatus.synced).length;

  bool get isOnline => _network.isOnline.value;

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
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> _refreshFromLocal() async {
    final visible = await _productRepository.getVisibleLocalProducts();
    final pending = await _productRepository.getPendingLocalProducts();
    products.assignAll(visible);
    pendingCount.value = pending.length;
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
        _showInfoSnackbar(
          'لا يوجد اتصال بالإنترنت حالياً، ستتم المزامنة تلقائياً عند عودة الاتصال.',
        );
      }
      return;
    }

    isSyncing.value = true;
    errorMessage.value = '';

    try {
      await _productRepository.sync();
      await _refreshFromLocal();
      if (showFeedback) {
        _showSuccessSnackbar('تمت مزامنة المنتجات بنجاح');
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
      const fallback = 'تعذّر مزامنة المنتجات، يرجى المحاولة مرة أخرى.';
      if (products.isEmpty) {
        errorMessage.value = fallback;
      } else if (showFeedback) {
        _showErrorSnackbar(fallback);
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addProduct(String name, double price) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final result = await _productRepository.addProduct(
        name: name,
        price: price,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();

      if (result.syncedWithServer) {
        _showSuccessSnackbar('تمت إضافة المنتج بنجاح');
      } else {
        _showInfoSnackbar(
          'تم حفظ المنتج على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
        );
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('تعذّر إضافة المنتج، يرجى المحاولة مرة أخرى.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> editProduct(
    ProductModel product,
    String newName,
    double newPrice,
  ) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final result = await _productRepository.editProduct(
        product: product,
        newName: newName,
        newPrice: newPrice,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();

      if (result.syncedWithServer) {
        _showSuccessSnackbar('تم تحديث المنتج بنجاح');
      } else {
        _showInfoSnackbar(
          'تم حفظ التعديل على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
        );
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('تعذّر تحديث المنتج، يرجى المحاولة مرة أخرى.');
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
      _showSuccessSnackbar('تمت إزالة المنتج من هذا الجهاز');
      return true;
    } catch (_) {
      _showErrorSnackbar('تعذّرت إزالة المنتج من الجهاز، يرجى المحاولة مجدداً.');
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
        _showSuccessSnackbar('تم حذف المنتج نهائياً بنجاح');
      } else {
        _showInfoSnackbar(
          'تمت إزالة المنتج وسيُحذف نهائياً من الخادم عند عودة الاتصال',
        );
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showErrorSnackbar('تعذّر حذف المنتج، يرجى المحاولة مرة أخرى.');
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
    Get.offAllNamed(AppRoutes.login);
  }

  void _showSuccessSnackbar(String message) {
    Get.snackbar(
      'تم بنجاح',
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
      'تم الحفظ محلياً',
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
      'تنبيه',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.errorColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }
}
