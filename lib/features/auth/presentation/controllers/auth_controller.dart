import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/country_code_picker_field.dart';

class AuthController extends GetxController {
  AuthController({required this._authRepository});

  final AuthRepository _authRepository;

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

  final pendingEmail = ''.obs;
  final pendingPhone = ''.obs;
  final deliveryChannel = 'email'.obs;
  final trialVerificationCode = ''.obs;
  final resendSecondsLeft = 0.obs;

  Timer? _resendTimer;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static final RegExp _intlPhoneRegex = RegExp(r'^\d{8,12}$');

  /// Normalizes a phone number by converting Arabic/Persian numerals to English,
  /// removing non-digits/spaces, and stripping leading zeros.
  static String normalizePhoneNumber(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
    var normalized = raw.trim();
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
      normalized = normalized.replaceAll(persianDigits[i], i.toString());
    }
    var digitsOnly = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    while (digitsOnly.startsWith('0')) {
      digitsOnly = digitsOnly.substring(1);
    }
    return digitsOnly;
  }

  static String? validatePhoneNumber(
    String? raw, {
    required String countryCode,
  }) {
    final normalized = normalizePhoneNumber(raw ?? '');
    if (normalized.isEmpty) {
      return 'val_phone_required'.tr;
    }
    final country = CountryDialCodes.tryFindByCode(countryCode);
    if (country != null) {
      final regex = RegExp(country.phonePattern);
      if (!regex.hasMatch(normalized)) {
        return country.errorKey.tr;
      }
      return null;
    }
    if (!_intlPhoneRegex.hasMatch(normalized)) {
      return 'val_intl_phone_invalid'.tr;
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    syncFromRouteArguments(Get.arguments);
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    super.onClose();
  }

  void syncFromRouteArguments(dynamic args) {
    if (args is String && args.trim().isNotEmpty) {
      pendingEmail.value = args.trim();
    } else if (args is Map) {
      final emailArg = args['email']?.toString().trim();
      if (emailArg != null && emailArg.isNotEmpty) {
        pendingEmail.value = emailArg;
      }
      final codeArg = args['devOtp']?.toString().trim();
      if (codeArg != null && codeArg.isNotEmpty) {
        trialVerificationCode.value = codeArg;
      }
    }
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

  String? validateConfirmPasswordMatch(String? value, String expectedPassword) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'val_confirm_password_required'.tr;
    }
    if (text != expectedPassword) {
      return 'val_passwords_mismatch'.tr;
    }
    return null;
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (isLoading.value) return;

    isLoading.value = true;
    final trimmedEmail = email.trim();
    try {
      await _authRepository.login(
        email: trimmedEmail,
        password: password,
      );
      pendingEmail.value = '';
      pendingPhone.value = '';
      deliveryChannel.value = 'email';
      trialVerificationCode.value = '';
      Get.offAllNamed(AppRoutes.main);
    } on ApiFailure catch (failure) {
      if (failure.isEmailNotVerified) {
        pendingEmail.value = trimmedEmail;
        deliveryChannel.value = 'email';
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

  Future<bool> register({
    required String fullName,
    required String storeName,
    required String email,
    required String password,
    required String currency,
    String? countryCode,
    String? phoneNumber,
  }) async {
    if (isLoading.value) return false;

    isLoading.value = true;
    final trimmedEmail = email.trim();
    final cleanedCountry = countryCode?.trim();
    final normalizedPhone = phoneNumber != null
        ? normalizePhoneNumber(phoneNumber)
        : '';

    try {
      final result = await _authRepository.register(
        email: trimmedEmail,
        password: password,
        fullName: fullName.trim(),
        storeName: storeName.trim(),
        currency: currency,
        countryCode: (cleanedCountry != null && cleanedCountry.isNotEmpty)
            ? cleanedCountry
            : null,
        phoneNumber: normalizedPhone.isNotEmpty ? normalizedPhone : null,
      );

      pendingEmail.value = trimmedEmail;
      if (result.phoneNumber != null && result.phoneNumber!.isNotEmpty) {
        pendingPhone.value = result.phoneNumber!;
      } else if (cleanedCountry != null &&
          cleanedCountry.isNotEmpty &&
          normalizedPhone.isNotEmpty) {
        pendingPhone.value = '$cleanedCountry $normalizedPhone';
      } else {
        pendingPhone.value = normalizedPhone;
      }

      deliveryChannel.value = result.deliveryChannel ?? 'email';
      trialVerificationCode.value = result.devOtp ?? '';

      startResendCountdown();
      Get.toNamed(AppRoutes.verifyOtp);
      _showSuccessSnackbar(
        deliveryChannel.value == 'sms'
            ? 'register_success_otp_sms'.tr
            : 'register_success_otp'.tr,
      );
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      _showErrorSnackbar('err_register_failed'.tr);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp({required String code}) async {
    final cleanedCode = code.trim();
    if (cleanedCode.length != 6) {
      _showErrorSnackbar('otp_incomplete_error'.tr);
      return;
    }
    if (isLoading.value) return;

    isLoading.value = true;
    final email = pendingEmail.value.trim();
    try {
      await _authRepository.verifyOtp(
        email: email,
        code: cleanedCode,
      );

      trialVerificationCode.value = '';
      _resendTimer?.cancel();
      resendSecondsLeft.value = 0;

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

  Future<void> resendOtp({
    required String purpose,
    String? channel,
  }) async {
    if (resendSecondsLeft.value > 0 || isResending.value) return;
    final email = pendingEmail.value.trim();
    if (email.isEmpty) return;

    isResending.value = true;
    try {
      final result = await _authRepository.resendOtp(
        email: email,
        purpose: purpose,
        channel: channel,
      );
      if (result.devOtp != null && result.devOtp!.isNotEmpty) {
        trialVerificationCode.value = result.devOtp!;
      }
      final nextChannel = result.deliveryChannel ?? channel;
      if (nextChannel != null && nextChannel.isNotEmpty) {
        deliveryChannel.value = nextChannel.toLowerCase();
      }
      startResendCountdown();
      _showSuccessSnackbar(
        deliveryChannel.value == 'email' && channel == 'email'
            ? 'otp_resent_email_fallback_success'.tr
            : (deliveryChannel.value == 'sms'
                  ? 'otp_resent_sms_success'.tr
                  : 'otp_resent_success'.tr),
      );
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 429 &&
          failure.retryAfterSeconds != null &&
          failure.retryAfterSeconds! > 0) {
        startResendCountdown(failure.retryAfterSeconds!);
      }
      _showErrorSnackbar(failure.message);
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
    } finally {
      isResending.value = false;
    }
  }

  Future<bool> sendForgotPasswordCode({required String email}) async {
    if (isLoading.value) return false;

    isLoading.value = true;
    final trimmedEmail = email.trim();
    try {
      final result = await _authRepository.forgotPassword(email: trimmedEmail);
      pendingEmail.value = trimmedEmail;
      trialVerificationCode.value = result.devOtp ?? '';

      startResendCountdown();
      Get.toNamed(AppRoutes.resetPassword);
      _showSuccessSnackbar('forgot_code_sent'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    final cleanedCode = code.trim();
    if (cleanedCode.length != 6) {
      _showErrorSnackbar('otp_incomplete_error'.tr);
      return false;
    }
    if (isLoading.value) return false;

    isLoading.value = true;
    final email = pendingEmail.value.trim();
    try {
      await _authRepository.resetPassword(
        email: email,
        code: cleanedCode,
        newPassword: newPassword,
      );

      trialVerificationCode.value = '';
      _resendTimer?.cancel();
      resendSecondsLeft.value = 0;

      Get.offAllNamed(AppRoutes.login, arguments: email);
      _showSuccessSnackbar('reset_password_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showErrorSnackbar(failure.message);
      return false;
    } catch (_) {
      _showErrorSnackbar('err_unexpected'.tr);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  void _showSuccessSnackbar(String message) {
    if (Get.testMode && Get.overlayContext == null) return;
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
    if (Get.testMode && Get.overlayContext == null) return;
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
    if (Get.testMode && Get.overlayContext == null) return;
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
