import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class TokenStorageService extends GetxService {
  TokenStorageService({GetStorage? storage})
      : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  static const String _accessTokenKey = 'accessToken';
  static const String _refreshTokenKey = 'refreshToken';
  static const String _userEmailKey = 'userEmail';

  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
  }) async {
    await _storage.write(_accessTokenKey, accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(_refreshTokenKey, refreshToken);
    } else {
      await _storage.remove(_refreshTokenKey);
    }
    await _storage.write(_userEmailKey, userEmail);
  }

  String? get accessToken => _storage.read<String>(_accessTokenKey);

  String? get refreshToken => _storage.read<String>(_refreshTokenKey);

  String? get userEmail => _storage.read<String>(_userEmailKey);

  bool get hasValidSession {
    final token = accessToken;
    return token != null && token.trim().isNotEmpty;
  }

  Future<void> clearSession() async {
    await _storage.remove(_accessTokenKey);
    await _storage.remove(_refreshTokenKey);
    await _storage.remove(_userEmailKey);
  }
}
