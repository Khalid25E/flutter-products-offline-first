import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/config/api_config.dart';
import 'package:product_app/core/network/api_error_handler.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/features/auth/data/models/auth_response_model.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:product_app/features/auth/presentation/views/login_view.dart';
import 'package:product_app/features/products/data/models/product_model.dart';

class _InMemoryTokenStorage extends GetxService implements TokenStorageService {
  String? _accessToken;
  String? _refreshToken;
  String? _userEmail;

  @override
  String? get accessToken => _accessToken;

  @override
  String? get refreshToken => _refreshToken;

  @override
  String? get userEmail => _userEmail;

  @override
  bool get hasValidSession {
    final token = _accessToken;
    return token != null && token.trim().isNotEmpty;
  }

  @override
  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required String userEmail,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _userEmail = userEmail;
  }

  @override
  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _userEmail = null;
  }
}

void main() {
  tearDown(Get.reset);

  test('ProductModel parses camelCase and PascalCase JSON safely', () {
    final product1 = ProductModel.fromJson({
      'id': 1,
      'name': 'هاتف ذكي',
      'price': 1250,
    });
    expect(product1.id, 1);
    expect(product1.name, 'هاتف ذكي');
    expect(product1.price, 1250.0);

    final product2 = ProductModel.fromJson({
      'Id': 2,
      'Name': 'سماعة',
      'Price': 199.5,
    });
    expect(product2.id, 2);
    expect(product2.name, 'سماعة');
    expect(product2.price, 199.5);
  });

  test('AuthResponseModel supports token and accessToken keys', () {
    final model1 = AuthResponseModel.fromJson({'token': 'abc'});
    expect(model1.accessToken, 'abc');

    final model2 = AuthResponseModel.fromJson({
      'accessToken': 'xyz',
      'refreshToken': 'ref',
      'email': 'user@example.com',
    });
    expect(model2.accessToken, 'xyz');
    expect(model2.refreshToken, 'ref');
    expect(model2.email, 'user@example.com');
  });

  test('ApiErrorHandler translates Dio and Identity errors to clean Arabic', () {
    final timeoutError = DioException(
      requestOptions: RequestOptions(path: ApiConfig.productsEndpoint),
      type: DioExceptionType.connectionTimeout,
    );
    expect(
      ApiErrorHandler.handle(timeoutError).message,
      'استغرق الاتصال وقتاً أطول من المعتاد، يرجى المحاولة مرة أخرى.',
    );

    final login401 = DioException(
      requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
        statusCode: 401,
      ),
    );
    expect(
      ApiErrorHandler.handle(login401).message,
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
    );

    final identity400 = DioException(
      requestOptions: RequestOptions(path: ApiConfig.registerEndpoint),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: ApiConfig.registerEndpoint),
        statusCode: 400,
        data: [
          {'code': 'DuplicateEmail', 'description': 'Email already taken'},
        ],
      ),
    );
    expect(
      ApiErrorHandler.handle(identity400).message,
      'البريد الإلكتروني مستخدم مسبقاً.',
    );
  });

  testWidgets('LoginView renders Arabic UI without technical terms', (
    WidgetTester tester,
  ) async {
    final storage = _InMemoryTokenStorage();
    final dioClient = DioClient(tokenStorage: storage);
    final authRepository = AuthRepository(
      dioClient: dioClient,
      tokenStorage: storage,
    );
    Get.put<AuthController>(AuthController(authRepository: authRepository));

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ar'),
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
        home: const LoginView(),
      ),
    );

    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(find.text('إنشاء حساب جديد'), findsOneWidget);
  });
}
