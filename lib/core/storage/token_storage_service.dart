import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'staff_permissions.dart';

export 'staff_permissions.dart';

class TokenStorageService extends GetxService {
  TokenStorageService({GetStorage? storage})
    : _storage = storage ?? GetStorage();

  final GetStorage _storage;

  static const String _accessTokenKey = 'accessToken';
  static const String _refreshTokenKey = 'refreshToken';
  static const String _userEmailKey = 'userEmail';
  static const String _userRoleKey = 'userRole';
  static const String _userFullNameKey = 'userFullName';
  static const String _storeIdKey = 'storeId';
  static const String _storeNameKey = 'storeName';
  static const String _currencyKey = 'currency';
  static const String _permissionsKey = 'permissions';

  /// Increments whenever session/profile/permissions change so Obx widgets
  /// reactively rebuild without requiring a re-login.
  final sessionVersion = 0.obs;

  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
    String? userRole,
    String? userFullName,
    int? storeId,
    String? storeName,
    String? currency,
    StaffPermissions? permissions,
  }) async {
    await _storage.write(_accessTokenKey, accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(_refreshTokenKey, refreshToken);
    } else {
      await _storage.remove(_refreshTokenKey);
    }
    await _storage.write(_userEmailKey, userEmail);

    final resolvedRole = (userRole != null && userRole.trim().isNotEmpty)
        ? userRole.trim()
        : 'Owner';
    await _storage.write(_userRoleKey, resolvedRole);

    if (userFullName != null && userFullName.trim().isNotEmpty) {
      await _storage.write(_userFullNameKey, userFullName.trim());
    } else {
      await _storage.remove(_userFullNameKey);
    }

    if (storeId != null) {
      await _storage.write(_storeIdKey, storeId);
    } else {
      await _storage.remove(_storeIdKey);
    }

    if (storeName != null && storeName.trim().isNotEmpty) {
      await _storage.write(_storeNameKey, storeName.trim());
    } else {
      await _storage.remove(_storeNameKey);
    }

    if (currency != null && currency.trim().isNotEmpty) {
      await _storage.write(_currencyKey, currency.trim());
    } else {
      await _storage.write(_currencyKey, 'ر.ي');
    }

    final resolvedPermissions = resolvedRole.toLowerCase() == 'owner'
        ? const StaffPermissions.all()
        : (permissions ?? const StaffPermissions());
    await _storage.write(_permissionsKey, resolvedPermissions.toJson());
    sessionVersion.value++;
  }

  Future<void> updateStoreInfo({
    String? storeName,
    String? currency,
  }) async {
    if (storeName != null && storeName.trim().isNotEmpty) {
      await _storage.write(_storeNameKey, storeName.trim());
    }
    if (currency != null && currency.trim().isNotEmpty) {
      await _storage.write(_currencyKey, currency.trim());
    }
    sessionVersion.value++;
  }

  Future<void> updateUserProfile({
    String? userFullName,
    String? userRole,
    int? storeId,
    String? storeName,
    String? currency,
    StaffPermissions? permissions,
  }) async {
    if (userFullName != null && userFullName.trim().isNotEmpty) {
      await _storage.write(_userFullNameKey, userFullName.trim());
    }
    if (userRole != null && userRole.trim().isNotEmpty) {
      await _storage.write(_userRoleKey, userRole.trim());
    }
    if (storeId != null) {
      await _storage.write(_storeIdKey, storeId);
    }
    if (storeName != null && storeName.trim().isNotEmpty) {
      await _storage.write(_storeNameKey, storeName.trim());
    }
    if (currency != null && currency.trim().isNotEmpty) {
      await _storage.write(_currencyKey, currency.trim());
    }
    final activeRole = userRole?.trim().isNotEmpty == true
        ? userRole!.trim()
        : this.userRole;
    if (activeRole.toLowerCase() == 'owner') {
      await _storage.write(_permissionsKey, const StaffPermissions.all().toJson());
    } else if (permissions != null) {
      await _storage.write(_permissionsKey, permissions.toJson());
    }
    sessionVersion.value++;
  }

  String? get accessToken => _storage.read<String>(_accessTokenKey);

  String? get refreshToken => _storage.read<String>(_refreshTokenKey);

  String? get userEmail => _storage.read<String>(_userEmailKey);

  String get userRole {
    final stored = _storage.read<String>(_userRoleKey);
    if (stored != null && stored.trim().isNotEmpty) {
      return stored.trim();
    }
    return 'Owner';
  }

  String? get userFullName => _storage.read<String>(_userFullNameKey);

  int? get storeId {
    final raw = _storage.read<dynamic>(_storeIdKey);
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }

  String? get storeName {
    sessionVersion.value;
    return _storage.read<String>(_storeNameKey);
  }

  String get currency {
    sessionVersion.value;
    final stored = _storage.read<String>(_currencyKey);
    if (stored != null && stored.trim().isNotEmpty) {
      return stored.trim();
    }
    return 'ر.ي';
  }

  bool get isOwner {
    sessionVersion.value;
    return userRole.toLowerCase() == 'owner';
  }

  bool get isCashier {
    sessionVersion.value;
    return userRole.toLowerCase() == 'cashier';
  }

  StaffPermissions get permissions {
    sessionVersion.value;
    if (isOwner) return const StaffPermissions.all();
    final raw = _storage.read<dynamic>(_permissionsKey);
    if (raw is Map) {
      return StaffPermissions.fromJson(Map<String, dynamic>.from(raw));
    }
    return const StaffPermissions();
  }

  bool get canGiveDiscount => isOwner || permissions.canGiveDiscount;

  bool get canSellOnCredit => isOwner || permissions.canSellOnCredit;

  bool get canManageProducts => isOwner || permissions.canManageProducts;

  bool get canViewCostAndProfit => isOwner || permissions.canViewCostAndProfit;

  bool get canViewAllInvoices => isOwner || permissions.canViewAllInvoices;

  bool get hasValidSession {
    final token = accessToken;
    return token != null && token.trim().isNotEmpty;
  }

  /// Clears only authentication/session keys.
  /// Never touches `app_settings_box` (theme and language remain persisted).
  Future<void> clearSession() async {
    await _storage.remove(_accessTokenKey);
    await _storage.remove(_refreshTokenKey);
    await _storage.remove(_userEmailKey);
    await _storage.remove(_userRoleKey);
    await _storage.remove(_userFullNameKey);
    await _storage.remove(_storeIdKey);
    await _storage.remove(_storeNameKey);
    await _storage.remove(_currencyKey);
    await _storage.remove(_permissionsKey);
    sessionVersion.value++;
  }
}
