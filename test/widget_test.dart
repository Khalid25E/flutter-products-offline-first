import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';

import 'package:product_app/core/config/api_config.dart';
import 'package:product_app/core/network/api_error_handler.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/core/widgets/global_connection_banner.dart';
import 'package:product_app/features/auth/data/models/auth_response_model.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:product_app/features/auth/presentation/views/login_view.dart';
import 'package:product_app/features/products/data/datasources/hive_product_local_source.dart';
import 'package:product_app/features/products/data/datasources/product_local_source.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/products/presentation/views/products_view.dart';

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

class _InMemoryProductLocalSource implements ProductLocalSource {
  final Map<String, ProductModel> _items = {};

  @override
  Future<List<ProductModel>> getVisibleProducts() async {
    return _items.values
        .where((item) => item.syncStatus != SyncStatus.pendingDelete)
        .toList();
  }

  @override
  Future<List<ProductModel>> getPendingProducts() async {
    return _items.values
        .where((item) => item.syncStatus != SyncStatus.synced)
        .toList();
  }

  @override
  Future<ProductModel?> getByLocalId(String localId) async => _items[localId];

  @override
  Future<void> upsertProduct(ProductModel product) async {
    _items[product.localId] = product;
  }

  @override
  Future<void> upsertAll(List<ProductModel> products) async {
    for (final product in products) {
      _items[product.localId] = product;
    }
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    _items.remove(localId);
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    _items.removeWhere(
      (_, item) =>
          item.syncStatus == SyncStatus.synced &&
          (item.serverId == null || !activeServerIds.contains(item.serverId)),
    );
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }
}

void main() {
  tearDown(Get.reset);

  test('SyncStatus.fromName resolves all enum values and defaults safely', () {
    expect(SyncStatus.fromName('synced'), SyncStatus.synced);
    expect(SyncStatus.fromName('pendingCreate'), SyncStatus.pendingCreate);
    expect(SyncStatus.fromName('pendingUpdate'), SyncStatus.pendingUpdate);
    expect(SyncStatus.fromName('pendingDelete'), SyncStatus.pendingDelete);
    expect(SyncStatus.fromName('unknown'), SyncStatus.synced);
    expect(SyncStatus.fromName(null), SyncStatus.synced);
  });

  test('ProductModel handles server JSON, local map, and offline creation', () {
    final fromServer = ProductModel.fromServerJson({
      'id': 1,
      'name': 'هاتف ذكي',
      'price': 1250,
    });
    expect(fromServer.localId, 'server_1');
    expect(fromServer.serverId, 1);
    expect(fromServer.name, 'هاتف ذكي');
    expect(fromServer.price, 1250.0);
    expect(fromServer.syncStatus, SyncStatus.synced);
    expect(fromServer.toServerUpdateJson(), {
      'id': 1,
      'name': 'هاتف ذكي',
      'price': 1250.0,
    });

    final fromPascal = ProductModel.fromServerJson({
      'Id': 2,
      'Name': 'سماعة',
      'Price': 199.5,
    });
    expect(fromPascal.localId, 'server_2');
    expect(fromPascal.serverId, 2);
    expect(fromPascal.price, 199.5);

    final offline = ProductModel.createLocal(
      name: 'شاحن سريع',
      price: 85.5,
      localId: 'local_100',
    );
    expect(offline.localId, 'local_100');
    expect(offline.serverId, isNull);
    expect(offline.syncStatus, SyncStatus.pendingCreate);
    expect(offline.toServerCreateJson(), {
      'name': 'شاحن سريع',
      'price': 85.5,
    });

    final restored = ProductModel.fromLocalMap(offline.toLocalMap());
    expect(restored.localId, offline.localId);
    expect(restored.serverId, isNull);
    expect(restored.name, 'شاحن سريع');
    expect(restored.price, 85.5);
    expect(restored.syncStatus, SyncStatus.pendingCreate);
  });

  test('HiveProductLocalSource supports full offline CRUD and pending rules', () async {
    final tempDir = await Directory.systemTemp.createTemp('hive_products_test');
    Hive.init(tempDir.path);

    try {
      final source = HiveProductLocalSource(boxName: 'test_products_box');

      final syncedKeep = ProductModel(
        localId: 'server_1',
        serverId: 1,
        name: 'حاسوب محمول',
        price: 3500,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime(2026, 1, 1),
      );
      final syncedRemovedOnServer = ProductModel(
        localId: 'server_2',
        serverId: 2,
        name: 'فأرة لاسلكية',
        price: 120,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime(2026, 1, 2),
      );
      final pendingCreate = ProductModel.createLocal(
        name: 'لوحة مفاتيح',
        price: 250,
        localId: 'local_1',
        now: DateTime(2026, 1, 3),
      );
      final pendingUpdate = ProductModel(
        localId: 'server_3',
        serverId: 3,
        name: 'شاشة محدثة',
        price: 900,
        syncStatus: SyncStatus.pendingUpdate,
        updatedAt: DateTime(2026, 1, 4),
      );
      final pendingDelete = ProductModel(
        localId: 'server_4',
        serverId: 4,
        name: 'منتج للحذف',
        price: 50,
        syncStatus: SyncStatus.pendingDelete,
        updatedAt: DateTime(2026, 1, 5),
      );

      await source.upsertAll([
        syncedKeep,
        syncedRemovedOnServer,
        pendingCreate,
        pendingUpdate,
        pendingDelete,
      ]);

      final visible = await source.getVisibleProducts();
      expect(visible.length, 4);
      expect(visible.any((p) => p.localId == 'server_4'), isFalse);

      final pending = await source.getPendingProducts();
      expect(pending.length, 3);
      expect(
        pending.map((p) => p.localId).toList(),
        ['local_1', 'server_3', 'server_4'],
      );

      final found = await source.getByLocalId('server_3');
      expect(found?.name, 'شاشة محدثة');

      await source.clearSyncedNotInServerIds({1});
      expect(await source.getByLocalId('server_1'), isNotNull);
      expect(await source.getByLocalId('server_2'), isNull);
      // Pending records must remain untouched.
      expect(await source.getByLocalId('local_1'), isNotNull);
      expect(await source.getByLocalId('server_3'), isNotNull);
      expect(await source.getByLocalId('server_4'), isNotNull);

      await source.deleteByLocalId('local_1');
      expect(await source.getByLocalId('local_1'), isNull);

      await source.clearAll();
      expect(await source.getVisibleProducts(), isEmpty);
      expect(await source.getPendingProducts(), isEmpty);
    } finally {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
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

  testWidgets(
    'ProductsView renders stats bar, sync badges, dual delete dialog, and offline banner',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'test-token',
        userEmail: 'owner@example.com',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final localSource = _InMemoryProductLocalSource();
      await localSource.upsertAll([
        ProductModel(
          localId: 'server_1',
          serverId: 1,
          name: 'قهوة مختصة',
          price: 45,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime(2026, 1, 1),
        ),
        ProductModel.createLocal(
          name: 'شاي أخضر',
          price: 30,
          localId: 'local_1',
          now: DateTime(2026, 1, 2),
        ),
      ]);

      final repository = ProductRepository(
        dioClient: dioClient,
        localSource: localSource,
      );
      Get.put<ProductController>(
        ProductController(
          productRepository: repository,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('ar'),
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: GlobalConnectionBanner(child: child!),
          ),
          home: const ProductsView(),
        ),
      );
      await tester.pumpAndSettle();

      // Offline banner visible
      expect(
        find.text(
          'لا يوجد اتصال بالإنترنت — يتم الحفظ على الجهاز وستتم المزامنة تلقائياً عند عودة الاتصال',
        ),
        findsOneWidget,
      );

      // Stats bar & badges visible
      expect(find.text('الإجمالي: '), findsOneWidget);
      expect(find.text('متزامن: '), findsOneWidget);
      expect(find.text('بانتظار المزامنة: '), findsOneWidget);
      expect(find.text('متزامن'), findsOneWidget);
      expect(find.text('بانتظار الرفع'), findsOneWidget);

      // Open dual delete dialog
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('حذف المنتج'), findsOneWidget);
      expect(find.text('إزالة من هذا الجهاز فقط'), findsOneWidget);
      expect(find.text('حذف نهائي'), findsOneWidget);
      expect(find.text('إلغاء'), findsOneWidget);
    },
  );
}
