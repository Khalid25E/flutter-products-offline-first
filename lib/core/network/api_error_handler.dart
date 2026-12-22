import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../config/api_config.dart';
import '../localization/app_translations.dart';

class ApiFailure implements Exception {
  const ApiFailure({
    required this.message,
    this.statusCode,
    this.errorCode,
    this.devOtp,
    this.retryAfterSeconds,
  });

  final String message;
  final int? statusCode;

  /// Internal machine-readable code (e.g. EMAIL_NOT_VERIFIED). Never displayed in UI.
  final String? errorCode;

  /// Optional trial verification code returned by server in test environments.
  final String? devOtp;

  /// Optional cooldown duration in seconds returned on HTTP 429 responses.
  final int? retryAfterSeconds;

  bool get isEmailNotVerified =>
      errorCode?.toUpperCase() == 'EMAIL_NOT_VERIFIED';

  bool get isAccountDisabled =>
      errorCode?.toUpperCase() == 'ACCOUNT_DISABLED';

  @override
  String toString() => message;
}

class ApiErrorHandler {
  ApiErrorHandler._();

  static final Map<String, Map<String, String>> _fallbackTranslations =
      AppTranslations().keys;

  static String _msg(String key) {
    final translated = key.tr;
    if (translated != key) return translated;
    final lang = Get.locale?.languageCode == 'en' ? 'en' : 'ar';
    return _fallbackTranslations[lang]?[key] ??
        _fallbackTranslations['ar']?[key] ??
        key;
  }

  static ApiFailure handle(Object error) {
    if (error is ApiFailure) {
      return error;
    }

    if (error is DioException) {
      return _handleDioException(error);
    }

    return ApiFailure(message: _msg('err_unexpected'));
  }

  static ApiFailure _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiFailure(
          message: _msg('err_timeout'),
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiFailure(
          message: _msg('err_network'),
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.cancel:
        return ApiFailure(message: _msg('err_cancelled'));
      case DioExceptionType.badCertificate:
        return ApiFailure(message: _msg('err_certificate'));
      case DioExceptionType.unknown:
        return ApiFailure(message: _msg('err_network'));
      case DioExceptionType.badResponse:
        return _handleBadResponse(error);
    }
  }

  static ApiFailure _handleBadResponse(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    final path = error.requestOptions.path.toLowerCase();

    final detectedCode = _extractMachineCode(data);
    final devOtp = _extractDevOtp(data);

    if (detectedCode == 'EMAIL_NOT_VERIFIED') {
      return ApiFailure(
        message: _msg('verify_email_required'),
        statusCode: statusCode,
        errorCode: 'EMAIL_NOT_VERIFIED',
        devOtp: devOtp,
      );
    }

    if (statusCode == 401) {
      if (path.contains(ApiConfig.loginEndpoint.toLowerCase())) {
        return ApiFailure(
          message: _msg('err_invalid_credentials'),
          statusCode: statusCode,
        );
      }
      return ApiFailure(
        message: _msg('err_session_expired'),
        statusCode: statusCode,
      );
    }

    if (statusCode == 403) {
      if (detectedCode?.toUpperCase() == 'ACCOUNT_DISABLED') {
        return ApiFailure(
          message: _msg('account_disabled_error'),
          statusCode: statusCode,
          errorCode: 'ACCOUNT_DISABLED',
        );
      }
      return ApiFailure(
        message: _msg('err_forbidden'),
        statusCode: statusCode,
        errorCode: detectedCode,
      );
    }

    if (statusCode == 404) {
      return ApiFailure(
        message: _msg('err_not_found'),
        statusCode: statusCode,
      );
    }

    if (statusCode == 429) {
      final retrySeconds = _extractRetryAfterSeconds(
        data,
        error.response?.headers.value('retry-after'),
      );
      final msg = (retrySeconds != null && retrySeconds > 0)
          ? _msg('err_too_many_requests_wait').replaceAll(
              '@seconds',
              '$retrySeconds',
            )
          : _msg('err_too_many_requests');
      return ApiFailure(
        message: msg,
        statusCode: statusCode,
        retryAfterSeconds: retrySeconds,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return ApiFailure(
        message: _msg('err_server'),
        statusCode: statusCode,
      );
    }

    final parsedMessage = _extractErrorMessage(data);
    return ApiFailure(
      message: parsedMessage ?? _msg('err_invalid_input'),
      statusCode: statusCode,
      errorCode: detectedCode,
      devOtp: devOtp,
    );
  }

  static String? _extractMachineCode(dynamic data) {
    if (data is Map) {
      for (final key in ['code', 'errorCode', 'error', 'Code', 'ErrorCode']) {
        final raw = data[key]?.toString().trim();
        if (raw != null && raw.isNotEmpty) {
          if (raw.toUpperCase().contains('EMAIL_NOT_VERIFIED')) {
            return 'EMAIL_NOT_VERIFIED';
          }
          return raw;
        }
      }
      final msg =
          (data['message'] ?? data['detail'] ?? data['title'])?.toString() ??
          '';
      if (msg.toUpperCase().contains('EMAIL_NOT_VERIFIED') ||
          msg.toLowerCase().contains('email not verified') ||
          msg.toLowerCase().contains('not confirmed')) {
        return 'EMAIL_NOT_VERIFIED';
      }
    } else if (data is String) {
      if (data.toUpperCase().contains('EMAIL_NOT_VERIFIED') ||
          data.toLowerCase().contains('email not verified')) {
        return 'EMAIL_NOT_VERIFIED';
      }
    }
    return null;
  }

  static String? _extractDevOtp(dynamic data) {
    if (data is Map) {
      final raw = data['devOtp'] ?? data['DevOtp'] ?? data['otp'];
      if (raw != null && raw.toString().trim().isNotEmpty) {
        return raw.toString().trim();
      }
    }
    return null;
  }

  static int? _extractRetryAfterSeconds(dynamic data, String? headerValue) {
    if (data is Map) {
      final raw =
          data['retryAfterSeconds'] ??
          data['RetryAfterSeconds'] ??
          data['retryAfter'] ??
          data['RetryAfter'];
      if (raw is int) return raw;
      if (raw is num) return raw.ceil();
      final parsed = int.tryParse(raw?.toString().trim() ?? '');
      if (parsed != null) return parsed;
    }
    if (headerValue != null && headerValue.trim().isNotEmpty) {
      return int.tryParse(headerValue.trim());
    }
    return null;
  }

  static String? _extractErrorMessage(dynamic data) {
    if (data == null) return null;

    if (data is List) {
      final messages = <String>[];
      for (final item in data) {
        if (item is Map) {
          final code = item['code']?.toString();
          final description = item['description']?.toString();
          final translated = _translateIdentityError(
            code: code,
            description: description,
          );
          if (translated != null && translated.isNotEmpty) {
            messages.add(translated);
          }
        } else if (item is String) {
          final translated = _translateText(item);
          if (translated != null) {
            messages.add(translated);
          }
        }
      }
      if (messages.isNotEmpty) {
        return messages.toSet().join('\n');
      }
      return null;
    }

    if (data is Map) {
      final errorsField = data['errors'];
      if (errorsField is List) {
        final listMessage = _extractErrorMessage(errorsField);
        if (listMessage != null) return listMessage;
      }

      if (errorsField is Map) {
        final messages = <String>[];
        errorsField.forEach((key, value) {
          final fieldName = key.toString();
          if (value is List) {
            for (final msg in value) {
              final translated = _translateValidationError(
                field: fieldName,
                rawMessage: msg.toString(),
              );
              if (translated != null) {
                messages.add(translated);
              }
            }
          } else if (value != null) {
            final translated = _translateValidationError(
              field: fieldName,
              rawMessage: value.toString(),
            );
            if (translated != null) {
              messages.add(translated);
            }
          }
        });
        if (messages.isNotEmpty) {
          return messages.toSet().join('\n');
        }
      }

      final directMessage = data['message'] ?? data['detail'] ?? data['title'];
      if (directMessage != null) {
        return _translateText(directMessage.toString());
      }
    }

    if (data is String && data.trim().isNotEmpty) {
      return _translateText(data);
    }

    return null;
  }

  static String? _translateIdentityError({
    String? code,
    String? description,
  }) {
    if (code != null) {
      switch (code) {
        case 'DuplicateUserName':
        case 'DuplicateEmail':
          return _msg('err_duplicate_email');
        case 'InvalidEmail':
        case 'InvalidUserName':
          return _msg('err_invalid_email');
        case 'PasswordTooShort':
          return _msg('err_password_short');
        case 'PasswordRequiresNonAlphanumeric':
          return _msg('err_password_special');
        case 'PasswordRequiresDigit':
          return _msg('err_password_digit');
        case 'PasswordRequiresLower':
          return _msg('err_password_lower');
        case 'PasswordRequiresUpper':
          return _msg('err_password_upper');
        case 'PasswordRequiresUniqueChars':
          return _msg('err_password_unique');
        case 'InvalidToken':
          return _msg('err_invalid_code');
        case 'UserLockedOut':
          return _msg('err_locked_out');
      }
    }

    if (description != null && description.trim().isNotEmpty) {
      return _translateText(description);
    }

    return null;
  }

  static String? _translateValidationError({
    required String field,
    required String rawMessage,
  }) {
    final translated = _translateText(rawMessage);
    if (translated != null) return translated;

    final lowerField = field.toLowerCase();
    if (lowerField.contains('email')) {
      return _msg('val_email_invalid');
    }
    if (lowerField.contains('password')) {
      return _msg('val_password_required');
    }
    if (lowerField.contains('code') || lowerField.contains('otp')) {
      return _msg('err_invalid_code');
    }
    if (lowerField.contains('name')) {
      return _msg('val_product_name_required');
    }
    if (lowerField.contains('price')) {
      return _msg('val_price_invalid');
    }
    return _msg('err_invalid_input');
  }

  static String? _translateText(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.isEmpty) return null;

    if (lower.contains('email_not_verified') ||
        lower.contains('email not verified') ||
        lower.contains('not confirmed')) {
      return _msg('verify_email_required');
    }
    if (lower.contains('otp') ||
        (lower.contains('code') &&
            (lower.contains('invalid') ||
                lower.contains('expired') ||
                lower.contains('wrong')))) {
      return _msg('err_invalid_code');
    }
    if (lower.contains('already taken') ||
        lower.contains('already exists') ||
        lower.contains('duplicate')) {
      return _msg('err_duplicate_email');
    }
    if (lower.contains('invalid email') ||
        (lower.contains('email') && lower.contains('not a valid'))) {
      return _msg('err_invalid_email');
    }
    if (lower.contains('invalid credentials') ||
        lower.contains('incorrect') ||
        lower.contains('unauthorized') ||
        lower.contains('invalid login')) {
      return _msg('err_invalid_credentials');
    }
    if (lower.contains('non alphanumeric') ||
        lower.contains('special character')) {
      return _msg('err_password_special');
    }
    if (lower.contains('digit')) {
      return _msg('err_password_digit');
    }
    if (lower.contains('uppercase')) {
      return _msg('err_password_upper');
    }
    if (lower.contains('lowercase')) {
      return _msg('err_password_lower');
    }
    if (lower.contains('at least') && lower.contains('characters')) {
      return _msg('err_password_short');
    }
    if (lower.contains('required')) {
      return _msg('err_required_fields');
    }
    if (lower.contains('price')) {
      return _msg('val_price_invalid');
    }
    if (lower.contains('name')) {
      return _msg('val_product_name_required');
    }
    if (lower.contains('one or more validation errors')) {
      return _msg('err_invalid_input');
    }

    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(raw);
    if (hasArabic && !hasLatin) {
      return raw.trim();
    }

    return _msg('err_invalid_input');
  }
}
