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
    String? countryCode,
    String? phoneNumber,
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
          if (countryCode != null && countryCode.trim().isNotEmpty)
            'countryCode': countryCode.trim(),
          if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
            'phoneNumber': phoneNumber.trim(),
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
    String? channel,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.resendOtpEndpoint,
        data: {
          'email': email.trim(),
          'purpose': purpose,
          if (channel != null && channel.trim().isNotEmpty)
            'channel': channel.trim(),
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

  Future<void> refreshCurrentUser() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.authMeEndpoint);
      final data = response.data;
      if (data is! Map) return;
      final map = Map<String, dynamic>.from(data);

      final storeMap = map['store'] is Map
          ? Map<String, dynamic>.from(map['store'] as Map)
          : null;
      final role = map['role']?.toString().trim();
      final fullName = map['fullName']?.toString().trim();
      final storeId =
          (map['storeId'] as num?)?.toInt() ??
          (storeMap?['id'] as num?)?.toInt();
      final storeName =
          map['storeName']?.toString().trim() ??
          storeMap?['name']?.toString().trim();
      final currency =
          map['currency']?.toString().trim() ??
          storeMap?['currency']?.toString().trim();

      StaffPermissions? permissions;
      final rawPerms = map['permissions'];
      if (rawPerms is Map) {
        permissions = StaffPermissions.fromJson(
          Map<String, dynamic>.from(rawPerms),
        );
      } else if (map.containsKey('canGiveDiscount') ||
          map.containsKey('canSellOnCredit') ||
          map.containsKey('canManageProducts') ||
          map.containsKey('canViewCostAndProfit') ||
          map.containsKey('canViewAllInvoices')) {
        permissions = StaffPermissions.fromJson(map);
      }

      await _tokenStorage.updateUserProfile(
        userFullName: fullName,
        userRole: role,
        storeId: storeId,
        storeName: storeName,
        currency: currency,
        permissions: permissions,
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
