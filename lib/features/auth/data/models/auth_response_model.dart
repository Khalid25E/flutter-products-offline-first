import 'dart:convert';

import '../../../../core/storage/staff_permissions.dart';

class AuthResponseModel {
  const AuthResponseModel({
    required this.accessToken,
    this.refreshToken,
    this.email,
    this.role,
    this.fullName,
    this.storeId,
    this.storeName,
    this.currency,
    this.permissions,
  });

  final String accessToken;
  final String? refreshToken;
  final String? email;
  final String? role;
  final String? fullName;
  final int? storeId;
  final String? storeName;
  final String? currency;
  final StaffPermissions? permissions;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final token =
        (json['token'] ??
                json['accessToken'] ??
                json['Token'] ??
                json['AccessToken'] ??
                '')
            .toString();

    final claims = _decodeJwtPayload(token);
    final userMap = _asStringMap(json['user'] ?? json['User']);
    final storeMap = _asStringMap(
      json['store'] ?? json['Store'] ?? userMap?['store'] ?? userMap?['Store'],
    );
    final permissionsMap = _asStringMap(
      json['permissions'] ??
          json['Permissions'] ??
          userMap?['permissions'] ??
          userMap?['Permissions'],
    );

    final refresh = _firstString([
      json['refreshToken'],
      json['RefreshToken'],
    ]);

    final userEmail = _firstString([
      json['email'],
      json['userEmail'],
      json['Email'],
      json['UserEmail'],
      userMap?['email'],
      userMap?['Email'],
      claims['email'],
      claims['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress'],
    ]);

    final userRole = _firstString([
      json['role'],
      json['userRole'],
      json['Role'],
      json['UserRole'],
      userMap?['role'],
      userMap?['Role'],
      claims['role'],
      claims['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'],
    ]);

    final fullName = _firstString([
      json['fullName'],
      json['userFullName'],
      json['FullName'],
      json['UserFullName'],
      userMap?['fullName'],
      userMap?['FullName'],
      claims['fullName'],
      claims['name'],
    ]);

    final storeId = _firstInt([
      json['storeId'],
      json['StoreId'],
      userMap?['storeId'],
      userMap?['StoreId'],
      storeMap?['id'],
      storeMap?['Id'],
      claims['storeId'],
      claims['StoreId'],
    ]);

    final storeName = _firstString([
      json['storeName'],
      json['StoreName'],
      userMap?['storeName'],
      userMap?['StoreName'],
      storeMap?['name'],
      storeMap?['Name'],
      claims['storeName'],
      claims['StoreName'],
    ]);

    final currency = _firstString([
      json['currency'],
      json['Currency'],
      userMap?['currency'],
      userMap?['Currency'],
      storeMap?['currency'],
      storeMap?['Currency'],
      claims['currency'],
      claims['Currency'],
    ]);

    final isOwner = (userRole ?? 'Owner').toLowerCase() == 'owner';
    final StaffPermissions resolvedPermissions;
    if (isOwner) {
      resolvedPermissions = const StaffPermissions.all();
    } else if (permissionsMap != null) {
      resolvedPermissions = StaffPermissions.fromJson(permissionsMap);
    } else if (_hasPermissionKey(json)) {
      resolvedPermissions = StaffPermissions.fromJson(json);
    } else if (userMap != null && _hasPermissionKey(userMap)) {
      resolvedPermissions = StaffPermissions.fromJson(userMap);
    } else if (_hasPermissionKey(claims)) {
      resolvedPermissions = StaffPermissions.fromJson(claims);
    } else {
      resolvedPermissions = const StaffPermissions();
    }

    return AuthResponseModel(
      accessToken: token,
      refreshToken: refresh,
      email: userEmail,
      role: userRole,
      fullName: fullName,
      storeId: storeId,
      storeName: storeName,
      currency: currency,
      permissions: resolvedPermissions,
    );
  }

  static bool _hasPermissionKey(Map<String, dynamic> map) {
    return map.containsKey('canGiveDiscount') ||
        map.containsKey('canSellOnCredit') ||
        map.containsKey('canManageProducts') ||
        map.containsKey('canViewCostAndProfit') ||
        map.containsKey('canViewAllInvoices');
  }

  static Map<String, dynamic>? _asStringMap(dynamic raw) {
    if (raw is Map) {
      return raw.map<String, dynamic>(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    return null;
  }

  static String? _firstString(List<dynamic> values) {
    for (final value in values) {
      if (value is List && value.isNotEmpty) {
        final first = value.first?.toString().trim();
        if (first != null && first.isNotEmpty) return first;
      } else if (value != null) {
        final str = value.toString().trim();
        if (str.isNotEmpty) return str;
      }
    }
    return null;
  }

  static int? _firstInt(List<dynamic> values) {
    for (final value in values) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value != null) {
        final parsed = int.tryParse(value.toString().trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return const {};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final jsonMap = jsonDecode(decoded);
      if (jsonMap is Map) {
        return jsonMap.map<String, dynamic>(
          (key, value) => MapEntry(key.toString(), value),
        );
      }
    } catch (_) {
      // Ignore malformed or non-JWT tokens cleanly.
    }
    return const {};
  }
}

class OtpActionResponse {
  const OtpActionResponse({
    this.devOtp,
    this.message,
    this.deliveryChannel,
    this.phoneNumber,
  });

  final String? devOtp;
  final String? message;
  final String? deliveryChannel;
  final String? phoneNumber;

  bool get isSmsChannel => deliveryChannel?.toLowerCase() == 'sms';

  factory OtpActionResponse.fromDynamic(dynamic data) {
    if (data is Map) {
      final rawOtp =
          data['devOtp'] ?? data['DevOtp'] ?? data['otp'] ?? data['Otp'];
      final rawMessage = data['message'] ?? data['Message'];
      final rawChannel =
          data['deliveryChannel'] ??
          data['DeliveryChannel'] ??
          data['channel'] ??
          data['Channel'];
      final rawPhone =
          data['phoneNumber'] ??
          data['PhoneNumber'] ??
          data['maskedPhone'] ??
          data['phone'];
      final parsedChannel = rawChannel?.toString().trim().toLowerCase();
      return OtpActionResponse(
        devOtp: rawOtp?.toString().trim().isNotEmpty == true
            ? rawOtp.toString().trim()
            : null,
        message: rawMessage?.toString().trim(),
        deliveryChannel: (parsedChannel != null && parsedChannel.isNotEmpty)
            ? parsedChannel
            : null,
        phoneNumber: rawPhone?.toString().trim().isNotEmpty == true
            ? rawPhone.toString().trim()
            : null,
      );
    }
    return const OtpActionResponse();
  }
}
