import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/storage/staff_permissions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/staff_model.dart';
import '../../data/repositories/staff_repository.dart';

class StaffController extends GetxController {
  StaffController({required this._repository});

  final StaffRepository _repository;

  final staffList = <StaffMemberModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchStaff();
  }

  Future<void> fetchStaff({bool showLoader = true}) async {
    if (showLoader) isLoading.value = true;
    errorMessage.value = '';
    try {
      final list = await _repository.getStaff();
      staffList.assignAll(list);
    } on ApiFailure catch (failure) {
      errorMessage.value = failure.message;
    } catch (_) {
      errorMessage.value = 'err_unexpected'.tr;
    } finally {
      if (showLoader) isLoading.value = false;
    }
  }

  Future<bool> addStaff({
    required String fullName,
    required String email,
    required String password,
    required StaffPermissions permissions,
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.createStaff(
        fullName: fullName,
        email: email,
        password: password,
        permissions: permissions,
      );
      await fetchStaff(showLoader: false);
      _showSuccess('staff_added_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> toggleStaffStatus(StaffMemberModel member) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.toggleStatus(member.id);
      final idx = staffList.indexWhere((s) => s.id == member.id);
      if (idx != -1) {
        staffList[idx] = member.copyWith(isActive: !member.isActive);
      }
      _showSuccess('staff_status_updated'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateStaffPermissions(
    StaffMemberModel member,
    StaffPermissions permissions,
  ) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      await _repository.updatePermissions(member.id, permissions);
      final idx = staffList.indexWhere((s) => s.id == member.id);
      if (idx != -1) {
        staffList[idx] = member.copyWith(permissions: permissions);
      }
      _showSuccess('staff_permissions_updated'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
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
