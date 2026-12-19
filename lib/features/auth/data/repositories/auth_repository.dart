import 'package:get/get.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../models/auth_response_model.dart';

class AuthRepository {
  AuthRepository({
    required this._dioClient,
    required this._tokenStorage,
  });

  final DioClient _dioClient;
  final TokenStorageService _tokenStorage;

  Future<OtpActionResponse> register({
    required String email,
    required String password,
    String? fullName,
    String? storeName,
    String? currency,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.registerEndpoint,
        data: {
          'email': email.trim(),
          'password': password,
          if (fullName != null && fullName.trim().isNotEmpty)
            'fullName': fullName.trim(),
          if (storeName != null && storeName.trim().isNotEmpty)
            'storeName': storeName.trim(),
          if (currency != null && currency.trim().isNotEmpty)
            'currency': currency.trim(),
        },
      );
      return OtpActionResponse.fromDynamic(response.data);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String code,
  }) async {
    try {
      await _dioClient.dio.post(
        ApiConfig.verifyOtpEndpoint,
        data: {
          'email': email.trim(),
          'code': code.trim(),
        },
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<OtpActionResponse> resendOtp({
    required String email,
    required String purpose,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.resendOtpEndpoint,
        data: {
          'email': email.trim(),
          'purpose': purpose,
        },
      );
      return OtpActionResponse.fromDynamic(response.data);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.loginEndpoint,
        data: {
          'email': email.trim(),
          'password': password,
        },
      );

      final data = response.data;
      if (data is! Map) {
        throw ApiFailure(message: 'err_login_failed'.tr);
      }

      final authResponse = AuthResponseModel.fromJson(
        Map<String, dynamic>.from(data),
      );
      if (authResponse.accessToken.trim().isEmpty) {
        throw ApiFailure(message: 'err_login_failed'.tr);
      }

      await _saveAuthSession(authResponse, fallbackEmail: email);
      return authResponse;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<OtpActionResponse> forgotPassword({required String email}) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.forgotPasswordEndpoint,
        data: {
          'email': email.trim(),
        },
      );
      return OtpActionResponse.fromDynamic(response.data);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _dioClient.dio.post(
        ApiConfig.resetPasswordEndpoint,
        data: {
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        },
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dioClient.dio.post(
        ApiConfig.changePasswordEndpoint,
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteAccount({required String password}) async {
    try {
      await _dioClient.dio.delete(
        ApiConfig.deleteAccountEndpoint,
        data: {
          'password': password,
        },
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> _saveAuthSession(
    AuthResponseModel authResponse, {
    required String fallbackEmail,
  }) async {
    final resolvedEmail =
        (authResponse.email != null && authResponse.email!.trim().isNotEmpty)
        ? authResponse.email!.trim()
        : fallbackEmail.trim();

    await _tokenStorage.saveSession(
      accessToken: authResponse.accessToken,
      refreshToken: authResponse.refreshToken,
      userEmail: resolvedEmail,
      userRole: authResponse.role,
      userFullName: authResponse.fullName,
      storeId: authResponse.storeId,
      storeName: authResponse.storeName,
      currency: authResponse.currency,
      permissions: authResponse.permissions,
    );
  }

  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }
}
