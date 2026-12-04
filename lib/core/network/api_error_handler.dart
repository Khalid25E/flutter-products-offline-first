import 'package:dio/dio.dart';

import '../config/api_config.dart';

class ApiFailure implements Exception {
  const ApiFailure({
    required this.message,
    this.statusCode,
  });

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiErrorHandler {
  ApiErrorHandler._();

  static const String _networkErrorMessage =
      'تعذّر الاتصال بالخادم، يرجى التحقق من اتصال الإنترنت ثم المحاولة مجدداً.';
  static const String _timeoutMessage =
      'استغرق الاتصال وقتاً أطول من المعتاد، يرجى المحاولة مرة أخرى.';
  static const String _serverErrorMessage =
      'حدث خلل مؤقت في الخدمة، يرجى المحاولة لاحقاً.';
  static const String _invalidCredentialsMessage =
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
  static const String _sessionExpiredMessage =
      'انتهت جلستك، يرجى تسجيل الدخول مجدداً.';
  static const String _invalidInputMessage =
      'البيانات المدخلة غير صالحة، يرجى مراجعتها والمحاولة مجدداً.';
  static const String _unexpectedErrorMessage =
      'حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى.';

  static ApiFailure handle(Object error) {
    if (error is ApiFailure) {
      return error;
    }

    if (error is DioException) {
      return _handleDioException(error);
    }

    return const ApiFailure(message: _unexpectedErrorMessage);
  }

  static ApiFailure _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiFailure(
          message: _timeoutMessage,
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiFailure(
          message: _networkErrorMessage,
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.cancel:
        return const ApiFailure(message: 'تم إلغاء الطلب.');
      case DioExceptionType.badCertificate:
        return const ApiFailure(
          message: 'تعذّر التحقق من أمان الاتصال، يرجى المحاولة لاحقاً.',
        );
      case DioExceptionType.unknown:
        return const ApiFailure(message: _networkErrorMessage);
      case DioExceptionType.badResponse:
        return _handleBadResponse(error);
    }
  }

  static ApiFailure _handleBadResponse(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    final path = error.requestOptions.path.toLowerCase();

    if (statusCode == 401) {
      if (path.contains(ApiConfig.loginEndpoint.toLowerCase())) {
        return ApiFailure(
          message: _invalidCredentialsMessage,
          statusCode: statusCode,
        );
      }
      return ApiFailure(
        message: _sessionExpiredMessage,
        statusCode: statusCode,
      );
    }

    if (statusCode == 403) {
      return ApiFailure(
        message: 'ليس لديك صلاحية لتنفيذ هذه العملية.',
        statusCode: statusCode,
      );
    }

    if (statusCode == 404) {
      return ApiFailure(
        message: 'العنصر المطلوب غير موجود أو تم حذفه مسبقاً.',
        statusCode: statusCode,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return ApiFailure(
        message: _serverErrorMessage,
        statusCode: statusCode,
      );
    }

    final parsedMessage = _extractErrorMessage(data);
    return ApiFailure(
      message: parsedMessage ?? _invalidInputMessage,
      statusCode: statusCode,
    );
  }

  static String? _extractErrorMessage(dynamic data) {
    if (data == null) return null;

    // ASP.NET Core Identity errors list: [{"code": "...", "description": "..."}]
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
      // Check Identity array nested under "errors" if it's a List
      final errorsField = data['errors'];
      if (errorsField is List) {
        final listMessage = _extractErrorMessage(errorsField);
        if (listMessage != null) return listMessage;
      }

      // ASP.NET Core ProblemDetails validation errors map: {"errors": {"Field": ["..."]}}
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
          return 'البريد الإلكتروني مستخدم مسبقاً.';
        case 'InvalidEmail':
        case 'InvalidUserName':
          return 'صيغة البريد الإلكتروني غير صحيحة.';
        case 'PasswordTooShort':
          return 'كلمة المرور قصيرة جداً، يرجى اختيار كلمة مرور أطول.';
        case 'PasswordRequiresNonAlphanumeric':
          return 'كلمة المرور يجب أن تحتوي على رمز خاص واحد على الأقل.';
        case 'PasswordRequiresDigit':
          return 'كلمة المرور يجب أن تحتوي على رقم واحد على الأقل.';
        case 'PasswordRequiresLower':
          return 'كلمة المرور يجب أن تحتوي على حرف صغير واحد على الأقل.';
        case 'PasswordRequiresUpper':
          return 'كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل.';
        case 'PasswordRequiresUniqueChars':
          return 'كلمة المرور يجب أن تحتوي على أحرف متنوعة أكثر.';
        case 'InvalidToken':
          return 'انتهت صلاحية الجلسة، يرجى إعادة المحاولة.';
        case 'UserLockedOut':
          return 'تم قفل الحساب مؤقتاً لكثرة المحاولات، يرجى المحاولة لاحقاً.';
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
      return 'يرجى إدخال بريد إلكتروني صحيح.';
    }
    if (lowerField.contains('password')) {
      return 'يرجى إدخال كلمة مرور صالحة.';
    }
    if (lowerField.contains('name')) {
      return 'يرجى إدخال اسم منتج صحيح.';
    }
    if (lowerField.contains('price')) {
      return 'يرجى إدخال سعر صحيح أكبر من صفر.';
    }
    return _invalidInputMessage;
  }

  static String? _translateText(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.isEmpty) return null;

    if (lower.contains('already taken') ||
        lower.contains('already exists') ||
        lower.contains('duplicate')) {
      return 'البريد الإلكتروني مستخدم مسبقاً.';
    }
    if (lower.contains('invalid email') ||
        (lower.contains('email') && lower.contains('not a valid'))) {
      return 'صيغة البريد الإلكتروني غير صحيحة.';
    }
    if (lower.contains('invalid credentials') ||
        lower.contains('incorrect') ||
        lower.contains('unauthorized') ||
        lower.contains('invalid login')) {
      return _invalidCredentialsMessage;
    }
    if (lower.contains('non alphanumeric') ||
        lower.contains('special character')) {
      return 'كلمة المرور يجب أن تحتوي على رمز خاص واحد على الأقل.';
    }
    if (lower.contains('digit')) {
      return 'كلمة المرور يجب أن تحتوي على رقم واحد على الأقل.';
    }
    if (lower.contains('uppercase')) {
      return 'كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل.';
    }
    if (lower.contains('lowercase')) {
      return 'كلمة المرور يجب أن تحتوي على حرف صغير واحد على الأقل.';
    }
    if (lower.contains('at least') && lower.contains('characters')) {
      return 'كلمة المرور قصيرة جداً، يرجى اختيار كلمة مرور أطول.';
    }
    if (lower.contains('required')) {
      return 'يرجى تعبئة جميع الحقول المطلوبة.';
    }
    if (lower.contains('price')) {
      return 'يرجى إدخال سعر صحيح أكبر من صفر.';
    }
    if (lower.contains('name')) {
      return 'يرجى إدخال اسم منتج صحيح.';
    }
    if (lower.contains('one or more validation errors')) {
      return _invalidInputMessage;
    }

    // If the text is already clean Arabic (contains Arabic characters and no banned technical words), keep it.
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(raw);
    if (hasArabic && !hasLatin) {
      return raw.trim();
    }

    // Never expose raw English or technical error text to the end user.
    return _invalidInputMessage;
  }
}
