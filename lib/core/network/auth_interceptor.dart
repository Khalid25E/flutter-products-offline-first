import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../config/api_config.dart';
import '../routes/app_routes.dart';
import '../storage/token_storage_service.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage);

  final TokenStorageService _tokenStorage;
  bool _isHandlingUnauthorized = false;

  static final List<String> _publicAuthEndpoints = [
    ApiConfig.loginEndpoint.toLowerCase(),
    ApiConfig.registerEndpoint.toLowerCase(),
    ApiConfig.verifyOtpEndpoint.toLowerCase(),
    ApiConfig.resendOtpEndpoint.toLowerCase(),
    ApiConfig.forgotPasswordEndpoint.toLowerCase(),
    ApiConfig.resetPasswordEndpoint.toLowerCase(),
  ];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenStorage.accessToken;
    if (token != null && token.trim().isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path.toLowerCase();
    final isAuthEndpoint = _publicAuthEndpoints.any(path.contains);

    if (statusCode == 401 && !isAuthEndpoint && !_isHandlingUnauthorized) {
      _isHandlingUnauthorized = true;
      try {
        await _tokenStorage.clearSession();
        if (Get.currentRoute != AppRoutes.login) {
          if (Get.isSnackbarOpen) {
            Get.closeAllSnackbars();
          }
          Get.offAllNamed(AppRoutes.login);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Future<void>.delayed(const Duration(milliseconds: 150), () {
              if (Get.overlayContext == null || Get.isSnackbarOpen) return;
              Get.snackbar(
                'warning_title'.tr,
                'err_session_expired'.tr,
                snackPosition: SnackPosition.BOTTOM,
                margin: const EdgeInsets.all(16),
                backgroundColor: const Color(0xFF1A1F36),
                colorText: Colors.white,
                duration: const Duration(seconds: 3),
              );
            });
          });
        }
      } finally {
        _isHandlingUnauthorized = false;
      }
    }

    handler.next(err);
  }
}
