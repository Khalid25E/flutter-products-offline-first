import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

class ProductController extends GetxController {
  ProductController({
    required this._productRepository,
    required this._tokenStorage,
  });

  final ProductRepository _productRepository;
  final TokenStorageService _tokenStorage;

  final products = <ProductModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  String get userEmail => _tokenStorage.userEmail ?? '';

  @override
  void onInit() {
    super.onInit();
    fetchProducts();
  }

  Future<void> fetchProducts({bool showLoader = true}) async {
    if (showLoader) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    try {
      final result = await _productRepository.getProducts();
      products.assignAll(result);
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
      if (!showLoader && products.isNotEmpty) {
        _showErrorSnackbar(failure.message);
      }
    } catch (_) {
      const fallback = 'تعذّر تحميل المنتجات، يرجى المحاولة مرة أخرى.';
      errorMessage.value = fallback;
      if (!showLoader && products.isNotEmpty) {
        _showErrorSnackbar(fallback);
      }
    } finally {
      if (showLoader) {
        isLoading.value = false;
      }
    }
  }

  Future<bool> addProduct(String name, double price) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final created = await _productRepository.createProduct(
        name: name.trim(),
        price: price,
      );

      if (created != null) {
        products.add(created);
      } else {
        await fetchProducts(showLoader: false);
      }

      _showSuccessSnackbar('تمت إضافة المنتج بنجاح');
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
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
      final trimmedName = newName.trim();
      await _productRepository.updateProduct(
        id: product.id,
        name: trimmedName,
        price: newPrice,
      );

      final index = products.indexWhere((item) => item.id == product.id);
      if (index != -1) {
        products[index] = product.copyWith(
          name: trimmedName,
          price: newPrice,
        );
      } else {
        await fetchProducts(showLoader: false);
      }

      _showSuccessSnackbar('تم تحديث المنتج بنجاح');
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      _showErrorSnackbar('تعذّر تحديث المنتج، يرجى المحاولة مرة أخرى.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      await _productRepository.deleteProduct(id);
      products.removeWhere((item) => item.id == id);
      _showSuccessSnackbar('تم حذف المنتج بنجاح');
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      _showErrorSnackbar('تعذّر حذف المنتج، يرجى المحاولة مرة أخرى.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearSession();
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
