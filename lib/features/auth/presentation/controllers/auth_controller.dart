import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';

class AuthController extends GetxController {
  AuthController({required this._authRepository});

  final AuthRepository _authRepository;

  final loginFormKey = GlobalKey<FormState>();
  final registerFormKey = GlobalKey<FormState>();

  final loginEmailController = TextEditingController();
  final loginPasswordController = TextEditingController();

  final registerEmailController = TextEditingController();
  final registerPasswordController = TextEditingController();
  final registerConfirmPasswordController = TextEditingController();

  final isLoading = false.obs;
  final isPasswordHidden = true.obs;
  final isRegisterPasswordHidden = true.obs;
  final isConfirmPasswordHidden = true.obs;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is String && args.trim().isNotEmpty) {
      loginEmailController.text = args.trim();
    }
  }

  @override
  void onClose() {
    loginEmailController.dispose();
    loginPasswordController.dispose();
    registerEmailController.dispose();
    registerPasswordController.dispose();
    registerConfirmPasswordController.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  void toggleRegisterPasswordVisibility() {
    isRegisterPasswordHidden.value = !isRegisterPasswordHidden.value;
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordHidden.value = !isConfirmPasswordHidden.value;
  }

  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'يرجى إدخال البريد الإلكتروني.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'يرجى إدخال بريد إلكتروني صحيح.';
    }
    return null;
  }

  String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'يرجى إدخال كلمة المرور.';
    }
    if (text.length < 6) {
      return 'كلمة المرور يجب أن تتكون من 6 أحرف على الأقل.';
    }
    return null;
  }

  String? validateConfirmPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'يرجى تأكيد كلمة المرور.';
    }
    if (text != registerPasswordController.text) {
      return 'كلمتا المرور غير متطابقتين.';
    }
    return null;
  }

  Future<void> login() async {
    final isValid = loginFormKey.currentState?.validate() ?? false;
    if (!isValid || isLoading.value) return;

    isLoading.value = true;
    try {
      await _authRepository.login(
        email: loginEmailController.text.trim(),
        password: loginPasswordController.text,
      );
      Get.offAllNamed(AppRoutes.products);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('تعذّر إتمام تسجيل الدخول، يرجى المحاولة مرة أخرى.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register() async {
    final isValid = registerFormKey.currentState?.validate() ?? false;
    if (!isValid || isLoading.value) return;

    isLoading.value = true;
    final email = registerEmailController.text.trim();
    try {
      await _authRepository.register(
        email: email,
        password: registerPasswordController.text,
      );

      loginEmailController.text = email;
      loginPasswordController.clear();
      registerPasswordController.clear();
      registerConfirmPasswordController.clear();

      if (Get.previousRoute == AppRoutes.login) {
        Get.back();
      } else {
        Get.offAllNamed(AppRoutes.login, arguments: email);
      }

      _showSuccessSnackbar('تم إنشاء الحساب بنجاح، يمكنك الآن تسجيل الدخول.');
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('تعذّر إنشاء الحساب، يرجى المحاولة مرة أخرى.');
    } finally {
      isLoading.value = false;
    }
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
