import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage_service.dart';

class StoreSettingsRepository {
  StoreSettingsRepository({
    required this._dioClient,
    required this._tokenStorage,
  });

  final DioClient _dioClient;
  final TokenStorageService _tokenStorage;

  Future<void> updateStore({
    required String name,
    required String currency,
  }) async {
    try {
      await _dioClient.dio.put(
        ApiConfig.storeEndpoint,
        data: {
          'name': name.trim(),
          'currency': currency.trim(),
        },
      );
      await _tokenStorage.updateStoreInfo(
        storeName: name.trim(),
        currency: currency.trim(),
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
}
