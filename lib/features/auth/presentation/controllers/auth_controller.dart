import 'dart:async';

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
  final forgotPasswordFormKey = GlobalKey<FormState>();
  final resetPasswordFormKey = GlobalKey<FormState>();

  final loginEmailController = TextEditingController();
  final loginPasswordController = TextEditingController();

  final registerFullNameController = TextEditingController();
  final registerStoreNameController = TextEditingController();
  final registerEmailController = TextEditingController();
  final registerPasswordController = TextEditingController();
  final registerConfirmPasswordController = TextEditingController();

  final forgotEmailController = TextEditingController();
  final resetNewPasswordController = TextEditingController();
  final resetConfirmPasswordController = TextEditingController();

  static const List<String> availableCurrencies = [
    'ر.ي',
    'ر.س',
    r'$',
    'د.إ',
    'ج.م',
  ];

  final selectedCurrency = 'ر.ي'.obs;

  final isLoading = false.obs;
  final isResending = false.obs;
  final isPasswordHidden = true.obs;
  final isRegisterPasswordHidden = true.obs;
  final isConfirmPasswordHidden = true.obs;
  final isResetPasswordHidden = true.obs;
  final isResetConfirmPasswordHidden = true.obs;

  final pendingEmail = ''.obs;
  final trialVerificationCode = ''.obs;
  final otpCode = ''.obs;
  final resetOtpCode = ''.obs;
  final resendSecondsLeft = 0.obs;

  Timer? _resendTimer;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is String && args.trim().isNotEmpty) {
      loginEmailController.text = args.trim();
    } else if (args is Map) {
      final emailArg = args['email']?.toString().trim();
      if (emailArg != null && emailArg.isNotEmpty) {
        pendingEmail.value = emailArg;
        loginEmailController.text = emailArg;
      }
      final codeArg = args['devOtp']?.toString().trim();
      if (codeArg != null && codeArg.isNotEmpty) {
        trialVerificationCode.value = codeArg;
      }
    }
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    loginEmailController.dispose();
    loginPasswordController.dispose();
    registerFullNameController.dispose();
    registerStoreNameController.dispose();
    registerEmailController.dispose();
    registerPasswordController.dispose();
    registerConfirmPasswordController.dispose();
    forgotEmailController.dispose();
    resetNewPasswordController.dispose();
    resetConfirmPasswordController.dispose();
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

  void toggleResetPasswordVisibility() {
    isResetPasswordHidden.value = !isResetPasswordHidden.value;
  }

  void toggleResetConfirmPasswordVisibility() {
    isResetConfirmPasswordHidden.value = !isResetConfirmPasswordHidden.value;
  }

  void selectCurrency(String currency) {
    selectedCurrency.value = currency;
  }

  void startResendCountdown([int seconds = 60]) {
    _resendTimer?.cancel();
    resendSecondsLeft.value = seconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSecondsLeft.value <= 1) {
        resendSecondsLeft.value = 0;
        timer.cancel();
      } else {
        resendSecondsLeft.value -= 1;
      }
    });
  }

  String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'val_full_name_required'.tr;
    }
    if (trimmed.length < 2) {
      return 'val_full_name_short'.tr;
    }
    return null;
  }

  String? validateStoreName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'val_store_name_required'.tr;
    }
    if (trimmed.length < 2) {
      return 'val_store_name_short'.tr;
    }
    return null;
  }

  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'val_email_required'.tr;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'val_email_invalid'.tr;
    }
    return null;
  }

  String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'val_password_required'.tr;
    }
    if (text.length < 6) {
      return 'val_password_short'.tr;
    }
    return null;
  }

  String? validateConfirmPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'val_confirm_password_required'.tr;
    }
    if (text != registerPasswordController.text) {
      return 'val_passwords_mismatch'.tr;
    }
    return null;
  }

  String? validateResetConfirmPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'val_confirm_password_required'.tr;
    }
    if (text != resetNewPasswordController.text) {
      return 'val_passwords_mismatch'.tr;
    }
    return null;
  }

  Future<void> login() async {
    final isValid = loginFormKey.currentState?.validate() ?? false;
    if (!isValid || isLoading.value) return;

    isLoading.value = true;
    final email = loginEmailController.text.trim();
    try {
      await _authRepository.login(
        email: email,
        password: loginPasswordController.text,
      );
      Get.offAllNamed(AppRoutes.main);
    } on ApiFailure catch (failure) {
      if (failure.isEmailNotVerified) {
        pendingEmail.value = email;
        otpCode.value = '';
        trialVerificationCode.value = failure.devOtp ?? '';
        resendSecondsLeft.value = 0;
        Get.toNamed(AppRoutes.verifyOtp);
        _showInfoSnackbar(failure.message);
      } else {
        _showErrorSnackbar(failure.message);
      }
    } catch (_) {
      _showErrorSnackbar('err_login_failed'.tr);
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
      final result = await _authRepository.register(
        email: email,
        password: registerPasswordController.text,
        fullName: registerFullNameController.text.trim(),
        storeName: registerStoreNameController.text.trim(),
        currency: selectedCurrency.value,
      );

      pendingEmail.value = email;
      loginEmailController.text = email;
      otpCode.value = '';
      trialVerificationCode.value = result.devOtp ?? '';
      registerPasswordController.clear();
      registerConfirmPasswordController.clear();

      startResendCountdown();
      Get.toNamed(AppRoutes.verifyOtp);
      _showSuccessSnackbar('register_success_otp'.tr);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_register_failed'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp() async {
    final code = otpCode.value.trim();
    if (code.length != 6) {
      _showErrorSnackbar('otp_incomplete_error'.tr);
      return;
    }
    if (isLoading.value) return;

    isLoading.value = true;
    final email = pendingEmail.value.trim();
    try {
      await _authRepository.verifyOtp(
        email: email,
        code: code,
      );

      trialVerificationCode.value = '';
      otpCode.value = '';
      _resendTimer?.cancel();
      resendSecondsLeft.value = 0;

      loginEmailController.text = email;
      loginPasswordController.clear();
      Get.offAllNamed(AppRoutes.login, arguments: email);
      _showSuccessSnackbar('otp_verified_success'.tr);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_invalid_code'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendOtp({required String purpose}) async {
    if (resendSecondsLeft.value > 0 || isResending.value) return;
    final email = pendingEmail.value.trim();
    if (email.isEmpty) return;

    isResending.value = true;
    try {
      final result = await _authRepository.resendOtp(
        email: email,
        purpose: purpose,
      );
      if (result.devOtp != null && result.devOtp!.isNotEmpty) {
        trialVerificationCode.value = result.devOtp!;
      }
      startResendCountdown();
      _showSuccessSnackbar('otp_resent_success'.tr);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
    } finally {
      isResending.value = false;
    }
  }

  Future<void> sendForgotPasswordCode() async {
    final isValid = forgotPasswordFormKey.currentState?.validate() ?? false;
    if (!isValid || isLoading.value) return;

    isLoading.value = true;
    final email = forgotEmailController.text.trim();
    try {
      final result = await _authRepository.forgotPassword(email: email);
      pendingEmail.value = email;
      resetOtpCode.value = '';
      resetNewPasswordController.clear();
      resetConfirmPasswordController.clear();
      trialVerificationCode.value = result.devOtp ?? '';

      startResendCountdown();
      Get.toNamed(AppRoutes.resetPassword);
      _showSuccessSnackbar('forgot_code_sent'.tr);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resetPassword() async {
    final isValid = resetPasswordFormKey.currentState?.validate() ?? false;
    final code = resetOtpCode.value.trim();
    if (code.length != 6) {
      _showErrorSnackbar('otp_incomplete_error'.tr);
      return;
    }
    if (!isValid || isLoading.value) return;

    isLoading.value = true;
    final email = pendingEmail.value.trim();
    try {
      await _authRepository.resetPassword(
        email: email,
        code: code,
        newPassword: resetNewPasswordController.text,
      );

      trialVerificationCode.value = '';
      resetOtpCode.value = '';
      resetNewPasswordController.clear();
      resetConfirmPasswordController.clear();
      _resendTimer?.cancel();
      resendSecondsLeft.value = 0;

      loginEmailController.text = email;
      loginPasswordController.clear();
      Get.offAllNamed(AppRoutes.login, arguments: email);
      _showSuccessSnackbar('reset_password_success'.tr);
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
    } finally {
      isLoading.value = false;
    }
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
      'warning_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.primaryColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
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
