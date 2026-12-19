import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';

class CategoryController extends GetxController {
  CategoryController({
    required this._repository,
    required this._tokenStorage,
    required this._network,
  });

  final CategoryRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final categories = <CategoryModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final isSyncing = false.obs;

  Worker? _networkWorker;

  bool get isOwner => _tokenStorage.isOwner;

  @override
  void onInit() {
    super.onInit();
    _networkWorker = ever(_network.isOnline, (bool online) {
      if (online) {
        sync();
      }
    });
    fetchCategories();
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> _refreshFromLocal() async {
    final visible = await _repository.getVisibleLocalCategories();
    categories.assignAll(visible);
  }

  Future<void> fetchCategories({bool showLoader = true}) async {
    await _refreshFromLocal();
    final shouldShow = showLoader && categories.isEmpty;
    if (shouldShow) isLoading.value = true;
    try {
      if (_network.isOnline.value) {
        await sync();
      }
    } finally {
      if (shouldShow) isLoading.value = false;
    }
  }

  Future<void> sync() async {
    if (isSyncing.value ||
        !_network.isOnline.value ||
        !_tokenStorage.hasValidSession) {
      return;
    }
    isSyncing.value = true;
    try {
      await _repository.sync();
      await _refreshFromLocal();
    } catch (_) {
      await _refreshFromLocal();
    } finally {
      isSyncing.value = false;
    }
  }

  Future<bool> addCategory(String name) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      final result = await _repository.addCategory(
        name: name,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();
      if (result.syncedWithServer) {
        _showSuccess('category_added_success'.tr);
      } else {
        _showInfo('category_added_local'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showError(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showError('err_unexpected'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> editCategory(CategoryModel category, String newName) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      final result = await _repository.editCategory(
        category: category,
        newName: newName,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();
      if (result.syncedWithServer) {
        _showSuccess('category_updated_success'.tr);
      } else {
        _showInfo('category_updated_local'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showError(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showError('err_unexpected'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteCategory(CategoryModel category) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      final result = await _repository.deleteCategory(
        category: category,
        isOnline: _network.isOnline.value,
        onLocalSaved: _refreshFromLocal,
      );
      await _refreshFromLocal();
      if (result.syncedWithServer) {
        _showSuccess('category_deleted_success'.tr);
      } else {
        _showInfo('category_deleted_pending'.tr);
      }
      return true;
    } on ApiFailure catch (failure) {
      await _refreshFromLocal();
      _showError(failure.message);
      return false;
    } catch (_) {
      await _refreshFromLocal();
      _showError('err_unexpected'.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  void _showSuccess(String message) {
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
