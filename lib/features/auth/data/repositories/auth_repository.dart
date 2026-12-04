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

  Future<void> register({
    required String email,
    required String password,
  }) async {
    try {
      await _dioClient.dio.post(
        ApiConfig.registerEndpoint,
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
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
      if (data is! Map<String, dynamic>) {
        throw const ApiFailure(
          message: 'تعذّر إتمام تسجيل الدخول، يرجى المحاولة مجدداً.',
        );
      }

      final authResponse = AuthResponseModel.fromJson(data);
      if (authResponse.accessToken.trim().isEmpty) {
        throw const ApiFailure(
          message: 'تعذّر إتمام تسجيل الدخول، يرجى المحاولة مجدداً.',
        );
      }

      final resolvedEmail =
          (authResponse.email != null && authResponse.email!.trim().isNotEmpty)
          ? authResponse.email!.trim()
          : email.trim();

      await _tokenStorage.saveSession(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
        userEmail: resolvedEmail,
      );

      return authResponse;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearSession();
  }
}
