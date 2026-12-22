import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';

import 'package:product_app/core/config/api_config.dart';
import 'package:product_app/core/localization/app_translations.dart';
import 'package:product_app/core/network/api_error_handler.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/routes/app_routes.dart';
import 'package:product_app/core/services/app_settings_service.dart';
import 'package:product_app/core/services/invoice_pdf_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/core/widgets/currency_dropdown_field.dart';
import 'package:product_app/core/widgets/global_connection_banner.dart';
import 'package:product_app/features/auth/data/models/auth_response_model.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/auth/presentation/bindings/auth_binding.dart';
import 'package:product_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:product_app/features/auth/presentation/views/forgot_password_view.dart';
import 'package:product_app/features/auth/presentation/views/login_view.dart';
import 'package:product_app/features/auth/presentation/views/reset_password_view.dart';
import 'package:product_app/features/auth/presentation/views/verify_otp_view.dart';
import 'package:product_app/features/categories/data/datasources/category_local_source.dart';
import 'package:product_app/features/categories/data/datasources/hive_category_local_source.dart';
import 'package:product_app/features/categories/data/models/category_model.dart';
import 'package:product_app/features/categories/data/repositories/category_repository.dart';
import 'package:product_app/features/categories/presentation/controllers/category_controller.dart';
import 'package:product_app/features/categories/presentation/views/categories_view.dart';
import 'package:product_app/features/customers/data/models/customer_model.dart';
import 'package:product_app/features/customers/data/repositories/customer_repository.dart';
import 'package:product_app/features/customers/presentation/controllers/customer_controller.dart';
import 'package:product_app/features/customers/presentation/views/customers_view.dart';
import 'package:product_app/features/dashboard/data/models/dashboard_summary_model.dart';
import 'package:product_app/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:product_app/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:product_app/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:product_app/features/expenses/data/models/expense_model.dart';
import 'package:product_app/features/expenses/data/repositories/expense_repository.dart';
import 'package:product_app/features/expenses/presentation/controllers/expense_controller.dart';
import 'package:product_app/features/expenses/presentation/views/expenses_view.dart';
import 'package:product_app/features/invoices/data/datasources/hive_invoice_local_source.dart';
import 'package:product_app/features/invoices/data/datasources/invoice_local_source.dart';
import 'package:product_app/features/invoices/data/models/invoice_model.dart';
import 'package:product_app/features/invoices/data/repositories/invoice_repository.dart';
import 'package:product_app/features/invoices/presentation/controllers/invoice_controller.dart';
import 'package:product_app/features/invoices/presentation/views/invoices_view.dart';
import 'package:product_app/features/pos/presentation/controllers/pos_controller.dart';
import 'package:product_app/features/pos/presentation/views/pos_view.dart';
import 'package:product_app/features/printer/data/services/thermal_printer_service.dart';
import 'package:product_app/features/printer/presentation/controllers/thermal_printer_controller.dart';
import 'package:product_app/features/printer/presentation/views/thermal_printer_view.dart';
import 'package:product_app/features/products/data/datasources/hive_product_local_source.dart';
import 'package:product_app/features/products/data/datasources/product_local_source.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/products/presentation/views/products_view.dart';
import 'package:product_app/features/purchases/data/models/purchase_model.dart';
import 'package:product_app/features/purchases/data/repositories/purchase_repository.dart';
import 'package:product_app/features/purchases/presentation/controllers/purchase_controller.dart';
import 'package:product_app/features/purchases/presentation/views/purchases_view.dart';
import 'package:product_app/features/reports/data/models/financial_report_model.dart';
import 'package:product_app/features/reports/data/services/report_excel_service.dart';
import 'package:product_app/features/reports/data/services/report_pdf_service.dart';
import 'package:product_app/features/reports/presentation/controllers/report_controller.dart';
import 'package:product_app/features/reports/presentation/views/reports_view.dart';
import 'package:product_app/features/settings/data/repositories/store_settings_repository.dart';
import 'package:product_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:product_app/features/settings/presentation/views/settings_view.dart';
import 'package:product_app/features/shifts/data/models/shift_model.dart';
import 'package:product_app/features/shell/presentation/controllers/main_shell_controller.dart';
import 'package:product_app/features/shell/presentation/views/main_shell_view.dart';

class _InMemoryTokenStorage extends GetxService implements TokenStorageService {
  @override
  final sessionVersion = 0.obs;

  String? _accessToken;
  String? _refreshToken;
  String? _userEmail;
  String _userRole = 'Owner';
  String? _userFullName;
  int? _storeId;
  String? _storeName;
  String _currency = 'ر.ي';
  StaffPermissions _permissions = const StaffPermissions.all();

  @override
  String? get accessToken => _accessToken;

  @override
  String? get refreshToken => _refreshToken;

  @override
  String? get userEmail => _userEmail;

  @override
  String get userRole => _userRole;

  @override
  String? get userFullName => _userFullName;

  @override
  int? get storeId => _storeId;

  @override
  String? get storeName => _storeName;

  @override
  String get currency => _currency;

  @override
  bool get isOwner {
    sessionVersion.value;
    return _userRole.toLowerCase() == 'owner';
  }

  @override
  bool get isCashier {
    sessionVersion.value;
    return _userRole.toLowerCase() == 'cashier';
  }

  @override
  StaffPermissions get permissions {
    sessionVersion.value;
    return isOwner ? const StaffPermissions.all() : _permissions;
  }

  @override
  bool get canGiveDiscount => isOwner || _permissions.canGiveDiscount;

  @override
  bool get canSellOnCredit => isOwner || _permissions.canSellOnCredit;

  @override
  bool get canManageProducts => isOwner || _permissions.canManageProducts;

  @override
  bool get canViewCostAndProfit => isOwner || _permissions.canViewCostAndProfit;

  @override
  bool get canViewAllInvoices => isOwner || _permissions.canViewAllInvoices;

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
    String? userRole,
    String? userFullName,
    int? storeId,
    String? storeName,
    String? currency,
    StaffPermissions? permissions,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _userEmail = userEmail;
    _userRole = (userRole != null && userRole.isNotEmpty) ? userRole : 'Owner';
    _userFullName = userFullName;
    _storeId = storeId;
    _storeName = storeName;
    _currency = (currency != null && currency.isNotEmpty) ? currency : 'ر.ي';
    _permissions = isOwner
        ? const StaffPermissions.all()
        : (permissions ?? const StaffPermissions());
  }

  @override
  Future<void> updateStoreInfo({String? storeName, String? currency}) async {
    if (storeName != null && storeName.isNotEmpty) _storeName = storeName;
    if (currency != null && currency.isNotEmpty) _currency = currency;
    sessionVersion.value++;
  }

  @override
  Future<void> updateUserProfile({
    String? userFullName,
    String? userRole,
    int? storeId,
    String? storeName,
    String? currency,
    StaffPermissions? permissions,
  }) async {
    if (userFullName != null && userFullName.isNotEmpty) {
      _userFullName = userFullName;
    }
    if (userRole != null && userRole.isNotEmpty) _userRole = userRole;
    if (storeId != null) _storeId = storeId;
    if (storeName != null && storeName.isNotEmpty) _storeName = storeName;
    if (currency != null && currency.isNotEmpty) _currency = currency;
    if (permissions != null) _permissions = permissions;
    sessionVersion.value++;
  }

  @override
  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _userEmail = null;
    _userRole = 'Owner';
    _userFullName = null;
    _storeId = null;
    _storeName = null;
    _currency = 'ر.ي';
    _permissions = const StaffPermissions();
  }
}

class _InMemorySettingsService extends GetxService
    implements AppSettingsService {
  @override
  final RxBool isDarkMode = false.obs;

  @override
  final RxString languageCode = 'ar'.obs;

  @override
  ThemeMode get themeMode =>
      isDarkMode.value ? ThemeMode.dark : ThemeMode.light;

  @override
  Locale get locale => Locale(languageCode.value);

  @override
  bool get isArabic => languageCode.value == 'ar';

  @override
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  @override
  Future<void> setDarkMode(bool dark) async {
    isDarkMode.value = dark;
  }

  @override
  Future<void> toggleTheme() => setDarkMode(!isDarkMode.value);

  @override
  Future<void> setLanguage(String code) async {
    final normalized = code == 'en' ? 'en' : 'ar';
    languageCode.value = normalized;
    Get.locale = Locale(normalized);
  }

  @override
  Future<void> toggleLanguage() => setLanguage(isArabic ? 'en' : 'ar');
}

class _InMemoryNotificationService extends GetxService
    implements NotificationService {
  @override
  final notifications = <AppNotificationItem>[].obs;

  @override
  int get unreadCount => notifications.where((item) => !item.isRead).length;

  @override
  Future<NotificationService> init() async => this;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> notifyLowStock({
    required String productName,
    required int stockQuantity,
  }) async {
    notifications.insert(
      0,
      AppNotificationItem(
        id: 'n_${notifications.length + 1}',
        title: 'notif_low_stock_title'.tr,
        body: 'notif_low_stock_body'.trParams({
          'name': productName,
          'qty': '$stockQuantity',
        }),
        type: AppNotificationType.lowStock,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> notifySyncComplete({required int syncedChangesCount}) async {
    if (syncedChangesCount <= 0) return;
    notifications.insert(
      0,
      AppNotificationItem(
        id: 'n_${notifications.length + 1}',
        title: 'notif_sync_complete_title'.tr,
        body: 'notif_sync_complete_body'.trParams({
          'count': '$syncedChangesCount',
        }),
        type: AppNotificationType.syncComplete,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markAsRead(String id) async {
    final idx = notifications.indexWhere((e) => e.id == id);
    if (idx != -1) {
      notifications[idx] = notifications[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    notifications.assignAll(
      notifications.map((e) => e.copyWith(isRead: true)).toList(),
    );
  }

  @override
  Future<void> clearAll() async {
    notifications.clear();
  }
}

class _InMemoryDashboardRepository implements DashboardRepository {
  _InMemoryDashboardRepository([this._cached]);

  DashboardSummaryModel? _cached;

  @override
  DashboardSummaryModel? getCachedSummary() => _cached;

  @override
  Future<DashboardSummaryModel> fetchRemoteSummary() async =>
      _cached ?? DashboardSummaryModel.empty();

  @override
  Future<void> clearCache() async {
    _cached = null;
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

class _InMemoryCategoryLocalSource implements CategoryLocalSource {
  final Map<String, CategoryModel> _items = {};

  @override
  Future<List<CategoryModel>> getVisibleCategories() async => _items.values
      .where((item) => item.syncStatus != SyncStatus.pendingDelete)
      .toList();

  @override
  Future<List<CategoryModel>> getPendingCategories() async => _items.values
      .where((item) => item.syncStatus != SyncStatus.synced)
      .toList();

  @override
  Future<CategoryModel?> getByLocalId(String localId) async => _items[localId];

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    _items[category.localId] = category;
  }

  @override
  Future<void> upsertAll(List<CategoryModel> categories) async {
    for (final category in categories) {
      _items[category.localId] = category;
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

class _InMemoryInvoiceLocalSource implements InvoiceLocalSource {
  final Map<String, InvoiceModel> _items = {};

  @override
  Future<List<InvoiceModel>> getAllInvoices() async => _items.values.toList();

  @override
  Future<List<InvoiceModel>> getPendingInvoices() async => _items.values
      .where((e) => e.syncStatus != SyncStatus.synced)
      .toList();

  @override
  Future<void> upsertInvoice(InvoiceModel invoice) async {
    _items[invoice.localId] = invoice;
  }

  @override
  Future<void> upsertAll(List<InvoiceModel> invoices) async {
    for (final inv in invoices) {
      _items[inv.localId] = inv;
    }
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    _items.remove(localId);
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    _items.removeWhere(
      (_, inv) =>
          inv.syncStatus == SyncStatus.synced &&
          (inv.serverId == null || !activeServerIds.contains(inv.serverId)),
    );
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    required super.dioClient,
    required super.tokenStorage,
  });

  String? lastResendChannel;

  @override
  Future<OtpActionResponse> forgotPassword({required String email}) async {
    return const OtpActionResponse(devOtp: '123456');
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<OtpActionResponse> resendOtp({
    required String email,
    required String purpose,
    String? channel,
  }) async {
    lastResendChannel = channel;
    return OtpActionResponse(
      devOtp: '654321',
      deliveryChannel: channel ?? 'email',
    );
  }
}

Widget _wrapTestApp({
  required Widget home,
  AppSettingsService? settings,
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
  bool withBanner = false,
}) {
  Widget buildApp(Locale activeLocale, ThemeMode activeTheme) {
    return GetMaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: activeTheme,
      translations: AppTranslations(),
      locale: activeLocale,
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: withBanner
          ? (context, child) => GlobalConnectionBanner(child: child!)
          : null,
      home: home,
    );
  }

  if (settings != null) {
    return Obx(() => buildApp(settings.locale, settings.themeMode));
  }
  return buildApp(locale, themeMode);
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.locale = const Locale('ar');
  });

  tearDown(() {
    Get.locale = const Locale('ar');
    Get.reset();
  });

  test('SyncStatus.fromName resolves all enum values and defaults safely', () {
    expect(SyncStatus.fromName('synced'), SyncStatus.synced);
    expect(SyncStatus.fromName('pendingCreate'), SyncStatus.pendingCreate);
    expect(SyncStatus.fromName('pendingUpdate'), SyncStatus.pendingUpdate);
    expect(SyncStatus.fromName('pendingDelete'), SyncStatus.pendingDelete);
    expect(SyncStatus.fromName('unknown'), SyncStatus.synced);
    expect(SyncStatus.fromName(null), SyncStatus.synced);
  });

  test(
    'StaffPermissions & AuthResponseModel parse all 5 flexible permissions',
    () {
      final header = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
      final payload = base64Url.encode(
        utf8.encode('{"role":"Cashier","fullName":"أحمد سالم"}'),
      );
      final jwt = '$header.$payload.signature';

      final cashierResp = AuthResponseModel.fromJson({
        'token': jwt,
        'role': 'Cashier',
        'permissions': {
          'canGiveDiscount': true,
          'canSellOnCredit': false,
          'canManageProducts': true,
          'canViewCostAndProfit': false,
          'canViewAllInvoices': true,
        },
      });
      expect(cashierResp.permissions?.canGiveDiscount, isTrue);
      expect(cashierResp.permissions?.canSellOnCredit, isFalse);
      expect(cashierResp.permissions?.canManageProducts, isTrue);
      expect(cashierResp.permissions?.canViewCostAndProfit, isFalse);
      expect(cashierResp.permissions?.canViewAllInvoices, isTrue);

      final ownerResp = AuthResponseModel.fromJson({
        'token': 'owner-token',
        'role': 'Owner',
      });
      expect(ownerResp.permissions?.canGiveDiscount, isTrue);
      expect(ownerResp.permissions?.canSellOnCredit, isTrue);
      expect(ownerResp.permissions?.canManageProducts, isTrue);
      expect(ownerResp.permissions?.canViewCostAndProfit, isTrue);
      expect(ownerResp.permissions?.canViewAllInvoices, isTrue);
    },
  );

  test(
    'ProductModel handles Phase 2 inventory fields across server JSON and local map',
    () {
      final fromServer = ProductModel.fromServerJson({
        'id': 1,
        'name': 'هاتف ذكي',
        'price': 1250,
        'costPrice': 980.5,
        'stockQuantity': 3,
        'minStockAlert': 5,
        'barcode': '628100001234',
        'categoryId': 4,
        'categoryName': 'إلكترونيات',
      });
      expect(fromServer.isLowStock, isTrue);
      final restored = ProductModel.fromLocalMap(fromServer.toLocalMap());
      expect(restored.costPrice, 980.5);
      expect(restored.barcode, '628100001234');
      expect(restored.categoryName, 'إلكترونيات');
    },
  );

  test(
    'Hive local sources (Products, Categories, Invoices) support offline CRUD',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'hive_cashierak_v3_test',
      );
      Hive.init(tempDir.path);

      try {
        final productSource = HiveProductLocalSource(boxName: 'p_box_v3');
        final categorySource = HiveCategoryLocalSource(boxName: 'c_box_v3');
        final invoiceSource = HiveInvoiceLocalSource(boxName: 'i_box_v3');

        await categorySource.upsertCategory(
          CategoryModel.createLocal(name: 'مشروبات', localId: 'local_cat_1'),
        );
        expect((await categorySource.getVisibleCategories()).length, 1);

        await productSource.upsertProduct(
          ProductModel(
            localId: 'server_1',
            serverId: 1,
            name: 'حاسوب محمول',
            price: 3500,
            costPrice: 2900,
            stockQuantity: 2,
            minStockAlert: 5,
            syncStatus: SyncStatus.synced,
            updatedAt: DateTime(2026, 1, 1),
          ),
        );
        expect((await productSource.getVisibleProducts()).length, 1);

        final offlineCredit = InvoiceModel.createOffline(
          items: const [
            InvoiceItemModel(
              productId: 1,
              productName: 'حاسوب محمول',
              quantity: 1,
              unitPrice: 3500,
              unitCostPrice: 2900,
            ),
          ],
          discount: 100,
          paymentMethod: 'Credit',
          customerName: 'عميل آجل',
          clientInvoiceId: 'INV-OFFLINE-1',
        );
        expect(offlineCredit.isCredit, isTrue);
        expect(offlineCredit.isPaid, isFalse);
        expect(offlineCredit.total, 3400);
        expect(offlineCredit.syncStatus, SyncStatus.pendingCreate);

        await invoiceSource.upsertInvoice(offlineCredit);
        final storedInvoices = await invoiceSource.getAllInvoices();
        expect(storedInvoices.length, 1);
        expect(storedInvoices.first.clientInvoiceId, 'INV-OFFLINE-1');
        expect(storedInvoices.first.customerName, 'عميل آجل');
        expect((await invoiceSource.getPendingInvoices()).length, 1);

        await productSource.clearAll();
        await categorySource.clearAll();
        await invoiceSource.clearAll();
      } finally {
        await Hive.close();
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    },
  );

  test(
    'PosController offline checkout saves pending invoice, deducts stock, and triggers low-stock alert',
    () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final notif = _InMemoryNotificationService();
      Get.put<NotificationService>(notif);

      final productLocal = _InMemoryProductLocalSource();
      final product = ProductModel(
        localId: 'server_1',
        serverId: 1,
        name: 'عسل طبيعي',
        price: 100,
        costPrice: 60,
        stockQuantity: 6,
        minStockAlert: 5,
        barcode: '777888',
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertProduct(product);

      final invoiceLocal = _InMemoryInvoiceLocalSource();
      final invoiceRepo = InvoiceRepository(
        dioClient: dioClient,
        localSource: invoiceLocal,
      );

      final posController = PosController(
        invoiceRepository: invoiceRepo,
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
      );

      posController.addToCart(product);
      posController.incrementQuantity(product.localId); // qty = 2
      final result = await posController.checkout();

      expect(result, isNotNull);
      expect(result!.syncedWithServer, isFalse);
      expect(result.invoice.total, 200);
      expect(posController.cartItems, isEmpty);

      final updatedProduct = await productLocal.getByLocalId('server_1');
      expect(updatedProduct?.stockQuantity, 4); // 6 - 2 = 4 (<= minStockAlert 5)
      expect(notif.notifications.length, 1);
      expect(notif.notifications.first.type, AppNotificationType.lowStock);
    },
  );

  test(
    'DashboardSummaryModel parses KPIs, unpaid debts, expenses, chart, and top sellers',
    () {
      final summary = DashboardSummaryModel.fromJson({
        'todaySales': 4500,
        'todayProfit': 1200,
        'todayExpenses': 250,
        'todayNetProfit': 950,
        'todayInvoicesCount': 14,
        'totalProductsCount': 40,
        'lowStockCount': 3,
        'totalUnpaidDebts': 1800,
        'unpaidDebtsCount': 4,
        'monthPurchasesTotal': 9200,
        'monthExpensesTotal': 1100,
      });
      expect(summary.todayNetProfit, 950);
      expect(summary.totalUnpaidDebts, 1800);
      expect(summary.monthPurchasesTotal, 9200);
    },
  );

  test(
    'TokenStorageService.clearSession preserves AppSettingsService theme and language',
    () async {
      final settings = _InMemorySettingsService();
      final tokenStorage = _InMemoryTokenStorage();

      await settings.setDarkMode(true);
      await settings.setLanguage('en');
      await tokenStorage.saveSession(
        accessToken: 'tok-123',
        userEmail: 'owner@cashierak.com',
        userRole: 'Owner',
      );
      await tokenStorage.clearSession();

      expect(tokenStorage.hasValidSession, isFalse);
      expect(settings.isDarkMode.value, isTrue);
      expect(settings.languageCode.value, 'en');
    },
  );

  test(
    'ApiErrorHandler translates Dio, Identity, and EMAIL_NOT_VERIFIED cleanly',
    () {
      final notVerified = DioException(
        requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
          statusCode: 403,
          data: {'code': 'EMAIL_NOT_VERIFIED', 'devOtp': '123456'},
        ),
      );
      final parsed = ApiErrorHandler.handle(notVerified);
      expect(parsed.isEmailNotVerified, isTrue);
      expect(parsed.message.contains('EMAIL_NOT_VERIFIED'), isFalse);
    },
  );

  testWidgets(
    'ProductsView respects Cashier flexible permissions (canManageProducts & canViewCostAndProfit) while keeping Delete Owner-only',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'cashier@example.com',
        userRole: 'Cashier',
        currency: 'ر.ي',
        permissions: const StaffPermissions(
          canManageProducts: true,
          canViewCostAndProfit: true,
        ),
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final localSource = _InMemoryProductLocalSource();
      await localSource.upsertProduct(
        ProductModel(
          localId: 'server_1',
          serverId: 1,
          name: 'عصير طبيعي',
          price: 25,
          costPrice: 12,
          stockQuantity: 10,
          minStockAlert: 5,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime(2026, 1, 1),
        ),
      );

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
        _wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      // Cashier with canManageProducts + canViewCostAndProfit sees Add, Edit, and Cost Price
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.textContaining('الشراء: 12'), findsOneWidget);
      // Delete remains Owner-only!
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    },
  );

  testWidgets(
    'ProductsView hides cost price and management controls for restricted Cashier',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'cashier@example.com',
        userRole: 'Cashier',
        currency: 'ر.ي',
        permissions: const StaffPermissions(),
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final localSource = _InMemoryProductLocalSource();
      await localSource.upsertProduct(
        ProductModel(
          localId: 'server_1',
          serverId: 1,
          name: 'عصير طبيعي',
          price: 25,
          costPrice: 12,
          stockQuantity: 10,
          minStockAlert: 5,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime(2026, 1, 1),
        ),
      );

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
        _wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('الشراء:'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );

  testWidgets(
    'SettingsView shows Delete Account & Store button for Owner only',
    (WidgetTester tester) async {
      final settings = _InMemorySettingsService();
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر الخير',
      );
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<SettingsController>(
        SettingsController(
          repository: StoreSettingsRepository(
            dioClient: dioClient,
            tokenStorage: storage,
          ),
          tokenStorage: storage,
          appSettings: settings,
        ),
      );

      await tester.pumpWidget(
        _wrapTestApp(home: const SettingsView(), settings: settings),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('حذف الحساب والمتجر نهائياً'),
        200,
      );
      expect(find.text('حذف الحساب والمتجر نهائياً'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginView and VerifyOtpView render cleanly with instant language switch',
    (WidgetTester tester) async {
      final settings = _InMemorySettingsService();
      Get.put<AppSettingsService>(settings);

      final storage = _InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      final authRepository = AuthRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      Get.put<AuthController>(AuthController(authRepository: authRepository));

      await tester.pumpWidget(
        _wrapTestApp(home: const LoginView(), settings: settings),
      );
      await tester.pumpAndSettle();

      expect(find.text('كاشيرك'), findsOneWidget);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('Cashierak'), findsOneWidget);
    },
  );

  testWidgets('VerifyOtpView renders 6 digit boxes and trial code banner', (
    WidgetTester tester,
  ) async {
    final storage = _InMemoryTokenStorage();
    final dioClient = DioClient(tokenStorage: storage);
    final authRepository = AuthRepository(
      dioClient: dioClient,
      tokenStorage: storage,
    );
    final controller = Get.put<AuthController>(
      AuthController(authRepository: authRepository),
    );
    controller.pendingEmail.value = 'store@example.com';
    controller.trialVerificationCode.value = '654321';

    await tester.pumpWidget(_wrapTestApp(home: const VerifyOtpView()));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNWidgets(6));
    expect(find.textContaining('654321'), findsOneWidget);
  });

  testWidgets(
    'DashboardView renders KPI cards, unpaid debts, chart, and low-stock sheet',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر البركة',
        currency: 'ر.ي',
      );
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);
      Get.put<NotificationService>(_InMemoryNotificationService());

      final cached = DashboardSummaryModel.fromJson({
        'todaySales': 3200,
        'todayNetProfit': 750,
        'todayExpenses': 150,
        'todayInvoicesCount': 9,
        'lowStockCount': 2,
        'totalUnpaidDebts': 640,
        'unpaidDebtsCount': 2,
        'monthPurchasesTotal': 5100,
        'lowStockProducts': [
          {'id': 1, 'name': 'أرز بسمتي', 'stockQuantity': 1, 'minStockAlert': 5},
        ],
        'last7DaysSales': [
          {'date': '2026-12-18', 'sales': 1800, 'profit': 400, 'invoicesCount': 4},
          {'date': '2026-12-19', 'sales': 3200, 'profit': 900, 'invoicesCount': 9},
        ],
        'cachedAt': DateTime.now().toIso8601String(),
      });

      Get.put<DashboardController>(
        DashboardController(
          repository: _InMemoryDashboardRepository(cached),
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const DashboardView()));
      await tester.pumpAndSettle();

      expect(find.text('مبيعات اليوم'), findsOneWidget);
      expect(find.text('الديون غير المسددة'), findsOneWidget);

      await tester.ensureVisible(find.text('النواقص'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('النواقص'));
      await tester.pumpAndSettle();
      expect(find.text('أرز بسمتي'), findsOneWidget);
    },
  );

  testWidgets('MainShellView renders 4 tabs for Owner with POS & Settings', (
    WidgetTester tester,
  ) async {
    final settings = _InMemorySettingsService();
    Get.put<AppSettingsService>(settings);

    final storage = _InMemoryTokenStorage();
    await storage.saveSession(
      accessToken: 'tok',
      userEmail: 'owner@store.com',
      userRole: 'Owner',
      storeName: 'متجر كاشيرك',
    );
    Get.put<TokenStorageService>(storage);

    final dioClient = DioClient(tokenStorage: storage);
    final network = NetworkService(autoStart: false);
    network.isOnline.value = false;
    Get.put<NetworkService>(network);
    Get.put<NotificationService>(_InMemoryNotificationService());

    final productLocal = _InMemoryProductLocalSource();
    final productRepo = ProductRepository(
      dioClient: dioClient,
      localSource: productLocal,
    );
    final categoryRepo = CategoryRepository(
      dioClient: dioClient,
      localSource: _InMemoryCategoryLocalSource(),
    );
    final invoiceRepo = InvoiceRepository(
      dioClient: dioClient,
      localSource: _InMemoryInvoiceLocalSource(),
    );

    Get.put<ProductController>(
      ProductController(
        productRepository: productRepo,
        tokenStorage: storage,
        network: network,
      ),
    );
    Get.put<CategoryController>(
      CategoryController(
        repository: categoryRepo,
        tokenStorage: storage,
        network: network,
      ),
    );
    Get.put<InvoiceController>(
      InvoiceController(
        repository: invoiceRepo,
        tokenStorage: storage,
        network: network,
      ),
    );
    Get.put<PosController>(
      PosController(
        invoiceRepository: invoiceRepo,
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
      ),
    );
    Get.put<DashboardController>(
      DashboardController(
        repository: _InMemoryDashboardRepository(DashboardSummaryModel.empty()),
        tokenStorage: storage,
        network: network,
      ),
    );
    Get.put<SettingsController>(
      SettingsController(
        repository: StoreSettingsRepository(
          dioClient: dioClient,
          tokenStorage: storage,
        ),
        tokenStorage: storage,
        appSettings: settings,
      ),
    );
    Get.put<MainShellController>(
      MainShellController(
        tokenStorage: storage,
        settings: settings,
        productRepository: productRepo,
      ),
    );

    await tester.pumpWidget(
      _wrapTestApp(
        home: const MainShellView(),
        settings: settings,
        withBanner: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(
      find.byWidgetPredicate((widget) => widget is PopScope),
      findsOneWidget,
    );
  });

  testWidgets(
    'CategoriesView dialog adds category and closes safely without dependents error',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final repo = CategoryRepository(
        dioClient: dioClient,
        localSource: _InMemoryCategoryLocalSource(),
      );
      Get.put<CategoryController>(
        CategoryController(
          repository: repo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const CategoriesView()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('إضافة قسم'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'مشروبات ساخنة');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('مشروبات ساخنة'), findsOneWidget);
    },
  );

  testWidgets(
    'InvoicesView empty state displays explanatory subtitle and ProductsView shows labeled Categories button',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final invoiceRepo = InvoiceRepository(
        dioClient: dioClient,
        localSource: _InMemoryInvoiceLocalSource(),
      );
      Get.put<InvoiceController>(
        InvoiceController(
          repository: invoiceRepo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const InvoicesView()));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ستظهر الفواتير هنا تلقائياً بعد إتمام أول عملية بيع من نقطة البيع.',
        ),
        findsOneWidget,
      );

      final productRepo = ProductRepository(
        dioClient: dioClient,
        localSource: _InMemoryProductLocalSource(),
      );
      Get.put<ProductController>(
        ProductController(
          productRepository: productRepo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(
        _wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('الأقسام'), findsOneWidget);
    },
  );

  test(
    'PosController prevents selling out-of-stock products and exceeding available stock',
    () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final productLocal = _InMemoryProductLocalSource();
      final outOfStockProduct = ProductModel(
        localId: 'server_zero',
        serverId: 10,
        name: 'قهوة عربية',
        price: 50,
        costPrice: 30,
        stockQuantity: 0,
        minStockAlert: 5,
        barcode: '000111',
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      final limitedStockProduct = ProductModel(
        localId: 'server_two',
        serverId: 11,
        name: 'شاي أخضر',
        price: 20,
        costPrice: 10,
        stockQuantity: 2,
        minStockAlert: 5,
        barcode: '000222',
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertAll([outOfStockProduct, limitedStockProduct]);

      final productController = Get.put<ProductController>(
        ProductController(
          productRepository: ProductRepository(
            dioClient: dioClient,
            localSource: productLocal,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );
      await productController.fetchProducts(showLoader: false);

      final posController = PosController(
        invoiceRepository: InvoiceRepository(
          dioClient: dioClient,
          localSource: _InMemoryInvoiceLocalSource(),
        ),
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
      );

      // 1) Block adding 0-stock product via button or barcode scan
      expect(posController.addToCart(outOfStockProduct), isFalse);
      expect(posController.addByBarcode('000111'), isFalse);
      expect(posController.cartItems, isEmpty);

      // 2) Allow adding up to stockQuantity (2), then block exceeding stock
      expect(posController.addToCart(limitedStockProduct), isTrue);
      expect(posController.totalItemsCount, 1);
      expect(posController.incrementQuantity(limitedStockProduct.localId), isTrue);
      expect(posController.totalItemsCount, 2);

      // Exceeding via incrementQuantity or addToCart or barcode must be blocked
      expect(
        posController.incrementQuantity(limitedStockProduct.localId),
        isFalse,
      );
      expect(posController.addToCart(limitedStockProduct), isFalse);
      expect(posController.addByBarcode('000222'), isFalse);
      expect(posController.totalItemsCount, 2);
    },
  );

  testWidgets(
    'PosView displays red Out of stock badge and disables add button for 0-stock product',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final productLocal = _InMemoryProductLocalSource();
      await productLocal.upsertAll([
        ProductModel(
          localId: 'server_zero',
          serverId: 10,
          name: 'سكر أبيض',
          price: 15,
          stockQuantity: 0,
          minStockAlert: 5,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        ),
        ProductModel(
          localId: 'server_ok',
          serverId: 11,
          name: 'زيت طبخ',
          price: 45,
          stockQuantity: 4,
          minStockAlert: 2,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        ),
      ]);

      final productController = Get.put<ProductController>(
        ProductController(
          productRepository: ProductRepository(
            dioClient: dioClient,
            localSource: productLocal,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );
      await productController.fetchProducts(showLoader: false);

      Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: _InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const PosView()));
      await tester.pumpAndSettle();

      expect(find.text('نفد المخزون'), findsOneWidget);

      final addButtons = tester
          .widgetList<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.add_rounded),
              matching: find.byType(IconButton),
            ),
          )
          .toList();
      expect(addButtons.length, 2);
      expect(addButtons.where((btn) => btn.onPressed == null).length, 1);
      expect(addButtons.where((btn) => btn.onPressed != null).length, 1);
    },
  );

  testWidgets(
    'CurrencyDropdownField displays flagged currencies and preserves initial value',
    (WidgetTester tester) async {
      String selected = 'ر.س';
      await tester.pumpWidget(
        _wrapTestApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: CurrencyDropdownField(
                selectedSymbol: selected,
                onChanged: (val) => selected = val,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('🇸🇦'), findsOneWidget);
      expect(find.textContaining('ريال سعودي'), findsOneWidget);
    },
  );

  test(
    'FinancialReportModel.compute calculates sales, cash/credit split, real net profit, purchases, unpaid debts, top sellers, and expense summaries accurately',
    () {
      final from = DateTime(2026, 12, 1);
      final to = DateTime(2026, 12, 20, 23, 59, 59);

      final invoices = [
        InvoiceModel(
          localId: 'inv_1',
          serverId: 1,
          clientInvoiceId: 'INV-1',
          subtotal: 300,
          discount: 0,
          total: 300,
          totalProfit: 120,
          paymentMethod: 'Cash',
          isPaid: true,
          items: const [
            InvoiceItemModel(
              productId: 1,
              productName: 'بن يمني',
              quantity: 3,
              unitPrice: 100,
              unitCostPrice: 60,
            ),
          ],
          createdAt: DateTime(2026, 12, 10),
          updatedAt: DateTime(2026, 12, 10),
        ),
        InvoiceModel(
          localId: 'inv_2',
          serverId: 2,
          clientInvoiceId: 'INV-2',
          subtotal: 250,
          discount: 50,
          total: 200,
          totalProfit: 80,
          paymentMethod: 'Credit',
          customerName: 'سعيد',
          isPaid: false,
          items: const [
            InvoiceItemModel(
              productId: 1,
              productName: 'بن يمني',
              quantity: 2,
              unitPrice: 100,
              unitCostPrice: 60,
            ),
            InvoiceItemModel(
              productId: 2,
              productName: 'هيل فاخر',
              quantity: 1,
              unitPrice: 50,
              unitCostPrice: 30,
            ),
          ],
          createdAt: DateTime(2026, 12, 12),
          updatedAt: DateTime(2026, 12, 12),
        ),
      ];

      final purchases = [
        PurchaseModel(
          id: 1,
          supplierName: 'مورد الجملة',
          totalAmount: 450,
          createdAt: DateTime(2026, 12, 5),
          items: const [],
        ),
      ];

      final expenses = [
        ExpenseModel(
          id: 1,
          title: 'فاتورة كهرباء',
          category: 'فواتير',
          amount: 45,
          expenseDate: DateTime(2026, 12, 8),
        ),
        ExpenseModel(
          id: 2,
          title: 'مياه',
          category: 'فواتير',
          amount: 15,
          expenseDate: DateTime(2026, 12, 9),
        ),
        ExpenseModel(
          id: 3,
          title: 'توصيل بضاعة',
          amount: 20,
          expenseDate: DateTime(2026, 12, 11),
        ),
      ];

      final report = FinancialReportModel.compute(
        from: from,
        to: to,
        invoices: invoices,
        purchases: purchases,
        expenses: expenses,
      );

      expect(report.totalSales, 500);
      expect(report.cashSales, 300);
      expect(report.creditSales, 200);
      expect(report.invoicesCount, 2);
      expect(report.totalSalesProfit, 200);
      expect(report.totalExpenses, 80);
      expect(report.realNetProfit, 120); // 200 - 80
      expect(report.totalPurchases, 450);
      expect(report.purchasesCount, 1);
      expect(report.totalUnpaidDebts, 200);
      expect(report.unpaidDebtsCount, 1);
      expect(report.topSellingProducts.length, 2);
      expect(report.topSellingProducts.first.productName, 'بن يمني');
      expect(report.topSellingProducts.first.totalQuantity, 5);
      expect(report.expenseSummaries.length, 2);
      expect(report.expenseSummaries.first.label, 'فواتير');
      expect(report.expenseSummaries.first.totalAmount, 60);
      expect(report.expenseSummaries.first.count, 2);
    },
  );

  testWidgets(
    'ReportsView displays period chips, financial summary, top sellers, and Export PDF button for Owner',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر البركة',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final invoiceLocal = _InMemoryInvoiceLocalSource();
      await invoiceLocal.upsertInvoice(
        InvoiceModel(
          localId: 'inv_10',
          serverId: 10,
          clientInvoiceId: 'INV-10',
          subtotal: 400,
          discount: 0,
          total: 400,
          totalProfit: 150,
          paymentMethod: 'Cash',
          isPaid: true,
          items: const [
            InvoiceItemModel(
              productId: 5,
              productName: 'عسل سدر',
              quantity: 2,
              unitPrice: 200,
              unitCostPrice: 125,
            ),
          ],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      Get.put<ReportController>(
        ReportController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: invoiceLocal,
          ),
          purchaseRepository: PurchaseRepository(dioClient: dioClient),
          expenseRepository: ExpenseRepository(dioClient: dioClient),
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const ReportsView()));
      await tester.pumpAndSettle();

      expect(find.text('التقارير المالية'), findsOneWidget);
      expect(find.text('اليوم'), findsOneWidget);
      expect(find.text('آخر 7 أيام'), findsOneWidget);
      expect(find.text('هذا الشهر'), findsWidgets);
      expect(find.text('فترة مخصصة'), findsOneWidget);
      expect(find.text('صافي الربح الحقيقي'), findsOneWidget);
      expect(find.text('150 ر.ي'), findsWidgets);
      expect(find.text('تصدير PDF'), findsOneWidget);
      expect(find.text('تصدير Excel'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('عسل سدر'),
        200,
        scrollable: find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('عسل سدر'), findsOneWidget);
    },
  );

  testWidgets(
    'Offline local Cairo fonts build valid Invoice and Financial Report PDFs in AR and EN locales',
    (WidgetTester tester) async {
      final invoice = InvoiceModel(
        localId: 'inv_pdf_1',
        serverId: 99,
        clientInvoiceId: 'INV-PDF-99',
        invoiceNumber: 'INV-0099',
        cashierName: 'أحمد صالح',
        subtotal: 250,
        discount: 0,
        total: 250,
        totalProfit: 100,
        paymentMethod: 'Cash',
        isPaid: true,
        items: const [
          InvoiceItemModel(
            productId: 1,
            productName: 'قهوة مختصة',
            quantity: 2,
            unitPrice: 125,
            unitCostPrice: 75,
          ),
        ],
        createdAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );

      final report = FinancialReportModel.compute(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 20),
        invoices: [invoice],
        purchases: const [],
        expenses: [
          ExpenseModel(
            id: 1,
            title: 'إيجار',
            category: 'تشغيل',
            amount: 30,
            expenseDate: DateTime(2026, 12, 15),
          ),
        ],
      );

      // Test in English locale with Arabic store/product/currency data
      Get.locale = const Locale('en');
      final pdfResults = await tester.runAsync(() async {
        final invoiceBytes = await InvoicePdfService.buildReceiptPdf(
          invoice: invoice,
          storeName: 'متجر الخير',
          currency: 'ر.ي',
        );
        final reportBytes = await ReportPdfService.buildReportPdf(
          report: report,
          storeName: 'متجر الخير',
          currency: 'ر.ي',
          periodLabel: 'This Month',
        );
        return (invoiceBytes, reportBytes);
      });

      expect(pdfResults, isNotNull);
      final (invoiceBytes, reportBytes) = pdfResults!;
      expect(invoiceBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(invoiceBytes.take(4)), '%PDF');
      expect(reportBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(reportBytes.take(4)), '%PDF');
    },
  );

  test(
    'CustomerModel parses summary, statement, payments, and cleans WhatsApp phone numbers accurately',
    () {
      final statement = CustomerStatementModel.fromJson({
        'customer': {
          'id': 7,
          'name': 'خالد العلي',
          'phone': '+967 ٧٧١-٢٣٤-٥٦٧',
          'notes': 'عميل دائم',
          'createdAt': '2026-12-01T10:00:00Z',
          'totalCredit': 1500,
          'totalPaid': 600,
          'remainingDebt': 900,
          'unpaidInvoicesCount': 2,
        },
        'creditInvoices': [
          {
            'id': 20,
            'invoiceNumber': 'INV-0020',
            'subtotal': 1000,
            'discount': 0,
            'total': 1000,
            'paymentMethod': 'Credit',
            'customerId': 7,
            'customerName': 'خالد العلي',
            'paidAmount': 400,
            'returnedAmount': 100,
            'remainingAmount': 500,
            'returnStatus': 'Partial',
            'isPaid': false,
            'createdAt': '2026-12-10T10:00:00Z',
            'items': [
              {
                'id': 101,
                'productId': 1,
                'productName': 'سكر',
                'quantity': 5,
                'returnedQuantity': 1,
                'unitPrice': 200,
                'lineTotal': 1000,
              },
            ],
          },
        ],
        'payments': [
          {
            'id': 3,
            'customerId': 7,
            'invoiceId': 20,
            'amount': 400,
            'notes': 'دفعة أولى',
            'paidAt': '2026-12-12T15:00:00Z',
          },
        ],
      });

      expect(statement.customer.hasDebt, isTrue);
      expect(statement.customer.remainingDebt, 900);
      expect(statement.customer.cleanedWhatsAppPhone, '967771234567');
      expect(statement.payments.length, 1);
      expect(statement.payments.first.amount, 400);
      expect(statement.creditInvoices.length, 1);
      expect(statement.creditInvoices.first.isPartiallyReturned, isTrue);
      expect(statement.creditInvoices.first.hasPartialPayment, isTrue);
      expect(statement.creditInvoices.first.items.first.returnableQuantity, 4);

      final zeroZeroPhone = CustomerModel.fromJson({
        'id': 8,
        'name': 'علي',
        'phone': '00966 50 123 4567',
        'createdAt': '2026-12-01T10:00:00Z',
      });
      expect(zeroZeroPhone.cleanedWhatsAppPhone, '966501234567');
    },
  );

  test(
    'InvoiceModel preserves partial payment and return metadata across local JSON encoding and ApiErrorHandler detects ACCOUNT_DISABLED',
    () {
      final serverInvoice = InvoiceModel.fromServerJson({
        'id': 42,
        'invoiceNumber': 'INV-0042',
        'subtotal': 500,
        'discount': 0,
        'total': 500,
        'paymentMethod': 'Credit',
        'customerId': 12,
        'customerName': 'سالم محمد',
        'paidAmount': 200,
        'returnedAmount': 100,
        'remainingAmount': 200,
        'returnStatus': 'Partial',
        'isPaid': false,
        'createdAt': '2026-12-15T12:00:00Z',
        'items': [
          {
            'id': 501,
            'productId': 3,
            'productName': 'أرز',
            'quantity': 5,
            'returnedQuantity': 1,
            'unitPrice': 100,
            'lineTotal': 500,
          },
        ],
      });

      expect(serverInvoice.canReturnItems, isTrue);
      expect(serverInvoice.isPartiallyReturned, isTrue);
      expect(serverInvoice.hasPartialPayment, isTrue);

      final restored = InvoiceModel.fromLocalMap(serverInvoice.toLocalMap());
      expect(restored.customerId, 12);
      expect(restored.paidAmount, 200);
      expect(restored.returnedAmount, 100);
      expect(restored.remainingAmount, 200);
      expect(restored.returnStatus, 'Partial');
      expect(restored.items.first.id, 501);
      expect(restored.items.first.returnedQuantity, 1);
      expect(restored.items.first.returnableQuantity, 4);

      final disabledErr = DioException(
        requestOptions: RequestOptions(path: ApiConfig.authMeEndpoint),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ApiConfig.authMeEndpoint),
          statusCode: 403,
          data: {'code': 'ACCOUNT_DISABLED', 'message': 'Account disabled'},
        ),
      );
      final parsed = ApiErrorHandler.handle(disabledErr);
      expect(parsed.isAccountDisabled, isTrue);
      expect(parsed.message.contains('ACCOUNT_DISABLED'), isFalse);
    },
  );

  testWidgets(
    'CustomersView displays search, debt filter, customer balance, and filters debtors cleanly',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر الخير',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final controller = Get.put<CustomerController>(
        CustomerController(
          repository: CustomerRepository(dioClient: dioClient),
          tokenStorage: storage,
          network: network,
        ),
      );
      controller.customers.assignAll([
        CustomerModel(
          id: 1,
          name: 'محمد الحربي',
          phone: '967771112233',
          createdAt: DateTime(2026, 12, 1),
          totalCredit: 800,
          totalPaid: 300,
          remainingDebt: 500,
          unpaidInvoicesCount: 1,
        ),
        CustomerModel(
          id: 2,
          name: 'ياسر عبدالله',
          phone: '967779998877',
          createdAt: DateTime(2026, 12, 2),
          totalCredit: 200,
          totalPaid: 200,
          remainingDebt: 0,
          unpaidInvoicesCount: 0,
        ),
      ]);

      await tester.pumpWidget(_wrapTestApp(home: const CustomersView()));
      await tester.pumpAndSettle();

      expect(find.text('العملاء والديون'), findsOneWidget);
      expect(find.text('محمد الحربي'), findsOneWidget);
      expect(find.text('ياسر عبدالله'), findsOneWidget);
      expect(find.textContaining('500 ر.ي'), findsWidgets);

      // Toggle "With Debt Only" filter
      await tester.tap(find.textContaining('عليه دين فقط'));
      await tester.pumpAndSettle();

      expect(find.text('محمد الحربي'), findsOneWidget);
      expect(find.text('ياسر عبدالله'), findsNothing);
    },
  );

  testWidgets(
    'InvoicesView displays partial return badge and paid/remaining tag for partial payment credit invoice',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final localSource = _InMemoryInvoiceLocalSource();
      await localSource.upsertInvoice(
        InvoiceModel.fromServerJson({
          'id': 77,
          'invoiceNumber': 'INV-0077',
          'subtotal': 600,
          'discount': 0,
          'total': 600,
          'paymentMethod': 'Credit',
          'customerId': 1,
          'customerName': 'عميل آجل',
          'paidAmount': 250,
          'returnedAmount': 100,
          'remainingAmount': 250,
          'returnStatus': 'Partial',
          'isPaid': false,
          'createdAt': DateTime.now().toIso8601String(),
          'items': [
            {
              'id': 1,
              'productId': 1,
              'productName': 'شاي',
              'quantity': 6,
              'returnedQuantity': 1,
              'unitPrice': 100,
              'lineTotal': 600,
            },
          ],
        }),
      );

      Get.put<InvoiceController>(
        InvoiceController(
          repository: InvoiceRepository(
            dioClient: dioClient,
            localSource: localSource,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const InvoicesView()));
      await tester.pumpAndSettle();

      expect(find.text('مرتجع جزئي'), findsOneWidget);
      expect(find.textContaining('المسدّد: 250 / المتبقي: 250'), findsOneWidget);
    },
  );

  test(
    'CashShiftModel parses live drawer totals and accurately identifies balanced, surplus, and shortage reconciliation',
    () {
      final balanced = CashShiftModel.fromJson({
        'id': 1,
        'userName': 'أحمد',
        'openedAt': '2026-12-20T08:00:00Z',
        'closedAt': '2026-12-20T16:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1200,
        'creditSalesTotal': 300,
        'cashRefundsTotal': 100,
        'customerPaymentsTotal': 200,
        'expensesTotal': 50,
        'expectedCash': 1750,
        'actualCash': 1750,
        'difference': 0,
      });
      expect(balanced.isBalanced, isTrue);
      expect(balanced.isSurplus, isFalse);
      expect(balanced.isShortage, isFalse);

      final surplus = CashShiftModel.fromJson({
        'id': 2,
        'openedAt': '2026-12-20T08:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1000,
        'creditSalesTotal': 0,
        'cashRefundsTotal': 0,
        'customerPaymentsTotal': 0,
        'expensesTotal': 0,
        'expectedCash': 1500,
        'actualCash': 1540,
      });
      expect(surplus.isSurplus, isTrue);
      expect(surplus.resolvedDifference, 40);

      final shortage = CashShiftModel.fromJson({
        'id': 3,
        'openedAt': '2026-12-20T08:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1000,
        'creditSalesTotal': 0,
        'cashRefundsTotal': 0,
        'customerPaymentsTotal': 0,
        'expensesTotal': 0,
        'expectedCash': 1500,
        'actualCash': 1475,
      });
      expect(shortage.isShortage, isTrue);
      expect(shortage.resolvedDifference, -25);
    },
  );

  test(
    'ProductModel expiry & multi-unit logic and PosController secondary-unit stock deduction work accurately',
    () async {
      final now = DateTime.now();
      final expiringProduct = ProductModel(
        localId: 'server_50',
        serverId: 50,
        name: 'مياه معدنية',
        price: 10,
        costPrice: 7,
        stockQuantity: 15,
        minStockAlert: 5,
        expiryDate: now.add(const Duration(days: 10)),
        unitName: 'حبة',
        secondaryUnitName: 'كرتون',
        secondaryUnitFactor: 12,
        secondaryUnitPrice: 108,
        syncStatus: SyncStatus.synced,
        updatedAt: now,
      );
      expect(expiringProduct.isExpired, isFalse);
      expect(expiringProduct.isExpiringSoon, isTrue);
      expect(expiringProduct.hasSecondaryUnit, isTrue);

      final restored = ProductModel.fromLocalMap(expiringProduct.toLocalMap());
      expect(restored.unitName, 'حبة');
      expect(restored.secondaryUnitName, 'كرتون');
      expect(restored.secondaryUnitFactor, 12);
      expect(restored.secondaryUnitPrice, 108);
      expect(restored.isExpiringSoon, isTrue);

      final expiredProduct = expiringProduct.copyWith(
        expiryDate: now.subtract(const Duration(days: 2)),
      );
      expect(expiredProduct.isExpired, isTrue);
      expect(expiredProduct.isExpiringSoon, isFalse);

      // Verify PosController multi-unit stock bounds and deduction
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final productLocal = _InMemoryProductLocalSource();
      await productLocal.upsertProduct(expiringProduct);

      final posController = PosController(
        invoiceRepository: InvoiceRepository(
          dioClient: dioClient,
          localSource: _InMemoryInvoiceLocalSource(),
        ),
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
      );

      // Stock is 15: 1 carton (12) succeeds; 2nd carton (24 > 15) must be blocked!
      expect(
        posController.addToCart(expiringProduct, useSecondaryUnit: true),
        isTrue,
      );
      expect(posController.baseUnitsInCartFor('server_50'), 12);
      expect(posController.finalTotal, 108);
      expect(
        posController.addToCart(expiringProduct, useSecondaryUnit: true),
        isFalse,
      );
      // Adding 3 single pieces (12 + 3 = 15) succeeds, 4th single piece blocked!
      expect(posController.addToCart(expiringProduct), isTrue);
      expect(posController.addToCart(expiringProduct), isTrue);
      expect(posController.addToCart(expiringProduct), isTrue);
      expect(posController.addToCart(expiringProduct), isFalse);
      expect(posController.finalTotal, 138); // 108 + 30

      final result = await posController.checkout();
      expect(result, isNotNull);
      expect(result!.invoice.total, 138);
      final afterProduct = await productLocal.getByLocalId('server_50');
      expect(afterProduct?.stockQuantity, 0); // 15 - 15 = 0
    },
  );

  test(
    'PurchaseRepository and ExpenseRepository support Offline-First pending queue and local stock increase',
    () async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
      );
      final dioClient = DioClient(tokenStorage: storage);

      final productLocal = _InMemoryProductLocalSource();
      await productLocal.upsertProduct(
        ProductModel(
          localId: ProductModel.serverLocalId(9),
          serverId: 9,
          name: 'حليب طازج',
          price: 15,
          costPrice: 10,
          stockQuantity: 4,
          minStockAlert: 5,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        ),
      );

      final purchaseRepo = PurchaseRepository(
        dioClient: dioClient,
        useMemoryStore: true,
      );
      final purchaseRes = await purchaseRepo.createPurchaseOfflineAware(
        supplierName: 'مورد الألبان',
        items: const [
          PurchaseItemModel(
            productId: 9,
            productName: 'حليب طازج',
            quantity: 10,
            unitCost: 10,
          ),
        ],
        isOnline: false,
        productLocalSource: productLocal,
      );
      expect(purchaseRes.syncedWithServer, isFalse);
      expect(purchaseRes.purchase?.isPendingSync, isTrue);
      expect(purchaseRepo.getPendingLocalPurchases().length, 1);
      expect(purchaseRepo.getLocalPurchases().length, 1);

      // Local stock should immediately increase from 4 to 14!
      final restocked = await productLocal.getByLocalId(
        ProductModel.serverLocalId(9),
      );
      expect(restocked?.stockQuantity, 14);

      final expenseRepo = ExpenseRepository(
        dioClient: dioClient,
        useMemoryStore: true,
      );
      final expenseRes = await expenseRepo.createExpenseOfflineAware(
        title: 'كهرباء المتجر',
        category: 'فواتير',
        amount: 75,
        isOnline: false,
      );
      expect(expenseRes.syncedWithServer, isFalse);
      expect(expenseRes.expense?.isPendingSync, isTrue);
      expect(expenseRepo.getPendingLocalExpenses().length, 1);
      expect(expenseRepo.getLocalExpenses().length, 1);
    },
  );

  test(
    'ReportExcelService generates a valid .xlsx workbook with 3 organized sheets',
    () {
      final report = FinancialReportModel.compute(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 20),
        invoices: [
          InvoiceModel(
            localId: 'inv_xl_1',
            serverId: 1,
            clientInvoiceId: 'INV-XL-1',
            subtotal: 500,
            discount: 0,
            total: 500,
            totalProfit: 180,
            paymentMethod: 'Cash',
            isPaid: true,
            items: const [
              InvoiceItemModel(
                productId: 1,
                productName: 'زعفران فاخر',
                quantity: 2,
                unitPrice: 250,
                unitCostPrice: 160,
              ),
            ],
            createdAt: DateTime(2026, 12, 10),
            updatedAt: DateTime(2026, 12, 10),
          ),
        ],
        purchases: const [],
        expenses: [
          ExpenseModel(
            id: 1,
            title: 'إيجار المحل',
            category: 'إيجار',
            amount: 50,
            expenseDate: DateTime(2026, 12, 12),
          ),
        ],
      );

      final bytes = ReportExcelService.buildReportExcel(
        report: report,
        storeName: 'متجر كاشيرك',
        currency: 'ر.ي',
        periodLabel: 'هذا الشهر',
      );

      // Valid XLSX files are ZIP archives starting with PK (0x50, 0x4B)
      expect(bytes.length, greaterThan(1000));
      expect(bytes[0], 0x50);
      expect(bytes[1], 0x4B);

      final decoded = Excel.decodeBytes(bytes);
      expect(decoded.tables.keys.length, 3);
      expect(decoded.tables.containsKey('الملخص المالي'), isTrue);
      expect(decoded.tables.containsKey('أكثر المنتجات مبيعاً'), isTrue);
      expect(decoded.tables.containsKey('ملخص المصاريف'), isTrue);
      expect(decoded.tables['أكثر المنتجات مبيعاً']!.maxRows, greaterThanOrEqualTo(2));
      expect(decoded.tables['ملخص المصاريف']!.maxRows, greaterThanOrEqualTo(2));
    },
  );

  testWidgets(
    'ThermalPrinterView renders 58mm/80mm options, paired printer selection, and test receipt button',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر البركة',
        currency: 'ر.ي',
      );

      final printerService = ThermalPrinterService(useMemoryStore: true);
      final controller = Get.put<ThermalPrinterController>(
        ThermalPrinterController(
          service: printerService,
          tokenStorage: storage,
        ),
      );
      controller.pairedDevices.assignAll(const [
        ThermalPrinterDevice(name: 'XP-58 Thermal', macAddress: '00:11:22:33:44:55'),
      ]);

      await tester.pumpWidget(_wrapTestApp(home: const ThermalPrinterView()));
      await tester.pumpAndSettle();

      expect(find.text('الطابعة الحرارية'), findsOneWidget);
      expect(find.text('58 ملم (صغير)'), findsOneWidget);
      expect(find.text('80 ملم (عريض)'), findsOneWidget);
      expect(find.text('XP-58 Thermal'), findsOneWidget);

      // Switch to 80mm paper width and select default printer
      await tester.tap(find.text('80 ملم (عريض)'));
      await tester.pumpAndSettle();
      expect(printerService.paperWidth, ThermalPaperWidth.mm80);

      await tester.tap(find.text('اختيار'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(printerService.hasSavedPrinter, isTrue);
      expect(printerService.savedPrinterMac, '00:11:22:33:44:55');
      expect(find.text('طباعة إيصال تجريبي'), findsOneWidget);
    },
  );

  testWidgets(
    'PosView uses Tablet Split View on wide screens (>= 720) with always-visible cart panel',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final productLocal = _InMemoryProductLocalSource();
      await productLocal.upsertProduct(
        ProductModel(
          localId: 'server_tab_1',
          serverId: 101,
          name: 'شوكولاتة داكنة',
          price: 35,
          stockQuantity: 10,
          minStockAlert: 2,
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        ),
      );

      final productController = Get.put<ProductController>(
        ProductController(
          productRepository: ProductRepository(
            dioClient: dioClient,
            localSource: productLocal,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );
      await productController.fetchProducts(showLoader: false);

      Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: _InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const PosView()));
      await tester.pumpAndSettle();

      // Wide layout must display Split View with side cart & checkout button visible immediately
      expect(find.byKey(const Key('pos_tablet_split_view')), findsOneWidget);
      expect(find.text('سلة المبيعات'), findsOneWidget);
      expect(find.text('إصدار الفاتورة'), findsOneWidget);
      expect(find.text('شوكولاتة داكنة'), findsOneWidget);

      // Tapping product adds it directly into the visible side cart panel
      await tester.tap(find.text('شوكولاتة داكنة'));
      await tester.pumpAndSettle();
      expect(find.text('35 ر.ي'), findsWidgets);
    },
  );

  testWidgets(
    'ExpensesView saves expense with title and Arabic-digit amount only when optional category and notes are blank',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final repo = ExpenseRepository(
        dioClient: dioClient,
        useMemoryStore: true,
      );
      final controller = Get.put<ExpenseController>(
        ExpenseController(
          repository: repo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const ExpensesView()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('إضافة مصروف'));
      await tester.pumpAndSettle();

      // Fill ONLY title and amount (Arabic numerals), leave category and notes empty
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'فاتورة ماء');
      await tester.enterText(fields.at(1), '١٥٠');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(controller.expenses.length, 1);
      expect(controller.expenses.first.title, 'فاتورة ماء');
      expect(controller.expenses.first.amount, 150);
      expect(controller.expenses.first.category, 'عام');
      expect(find.text('فاتورة ماء'), findsOneWidget);
    },
  );

  testWidgets(
    'PurchasesView shows Quick New Product button, labeled Add button, and auto-adds filled item on Save',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        currency: 'ر.ي',
      );
      final dioClient = DioClient(tokenStorage: storage);
      final network = NetworkService(autoStart: false);
      network.isOnline.value = false;
      Get.put<NetworkService>(network);

      final productLocal = _InMemoryProductLocalSource();
      Get.put<ProductController>(
        ProductController(
          productRepository: ProductRepository(
            dioClient: dioClient,
            localSource: productLocal,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );

      final purchaseRepo = PurchaseRepository(
        dioClient: dioClient,
        useMemoryStore: true,
      );
      final purchaseController = Get.put<PurchaseController>(
        PurchaseController(
          repository: purchaseRepo,
          tokenStorage: storage,
          network: network,
          productLocalSource: productLocal,
        ),
      );

      await tester.pumpWidget(_wrapTestApp(home: const PurchasesView()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('فاتورة شراء'));
      await tester.pumpAndSettle();

      expect(find.text('منتج جديد'), findsOneWidget);
      expect(find.text('إضافة'), findsOneWidget);

      // Fill supplier + custom item + qty + cost and tap Save directly without pressing Add first
      await tester.enterText(
        find.widgetWithText(TextFormField, 'اسم المورّد'),
        'مورد التجزئة',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'اسم المنتج'),
        'تمر فاخر',
      );
      await tester.enterText(find.widgetWithText(TextField, 'سعر الشراء'), '40');

      await tester.ensureVisible(find.text('حفظ'));
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(purchaseController.purchases.length, 1);
      expect(purchaseController.purchases.first.supplierName, 'مورد التجزئة');
      expect(purchaseController.purchases.first.items.length, 1);
      expect(purchaseController.purchases.first.items.first.productName, 'تمر فاخر');
    },
  );

  testWidgets(
    'Full password reset flow (Login -> Forgot -> Reset -> Get.offAllNamed(/login)) disposes cleanly with working email, password, and login button',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        _FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          translations: AppTranslations(),
          locale: const Locale('ar'),
          fallbackLocale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.login,
          getPages: [
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
            GetPage(
              name: AppRoutes.forgotPassword,
              page: () => const ForgotPasswordView(),
              binding: AuthBinding(),
            ),
            GetPage(
              name: AppRoutes.resetPassword,
              page: () => const ResetPasswordView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // 1) Start on LoginView and navigate to ForgotPasswordView
      expect(find.byType(LoginView), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'owner@cashierak.com',
      );
      await tester.tap(find.text('نسيت كلمة المرور؟'));
      await tester.pumpAndSettle();

      // 2) On ForgotPasswordView -> submit email -> navigate to ResetPasswordView
      expect(find.byType(ForgotPasswordView), findsOneWidget);
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 3) On ResetPasswordView -> auto-fill OTP + enter new password -> submit -> Get.offAllNamed('/login')
      expect(find.byType(ResetPasswordView), findsOneWidget);
      await tester.tap(find.text('تعبئة تلقائية'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور الجديدة'),
        'NewPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'NewPass@123',
      );
      await tester.ensureVisible(find.text('حفظ كلمة المرور الجديدة'));
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 4) Back on fresh LoginView via Get.offAllNamed('/login'): verify zero exceptions & intact fields!
      expect(tester.takeException(), isNull);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);

      final emailField = find.widgetWithText(TextFormField, 'البريد الإلكتروني');
      final passwordField = find.widgetWithText(TextFormField, 'كلمة المرور');
      final loginButton = find.widgetWithText(FilledButton, 'تسجيل الدخول');

      expect(emailField, findsOneWidget);
      expect(passwordField, findsOneWidget);
      expect(loginButton, findsOneWidget);

      // Verify pre-filled email and that password field accepts input without disposed-controller errors
      expect(find.text('owner@cashierak.com'), findsOneWidget);
      await tester.enterText(passwordField, 'NewPass@123');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Phone validation accepts all 5 Yemeni carriers (77, 78, 71, 73, 70), rejects invalid numbers, and ApiErrorHandler parses 429 retryAfterSeconds',
    () {
      // All 5 valid Yemeni carrier prefixes (including leading 0, spaces, Arabic digits)
      for (final valid in [
        '771234567',
        '0781234567',
        '71 123 4567',
        '٠٧٣١٢٣٤٥٦٧',
        '701234567',
      ]) {
        expect(
          AuthController.validatePhoneNumber(valid, countryCode: '+967'),
          isNull,
          reason: 'Expected $valid to be accepted for Yemen (+967)',
        );
      }

      // Invalid Yemeni prefixes or wrong lengths must be rejected
      for (final invalid in [
        '',
        '721234567',
        '751234567',
        '791234567',
        '501234567',
        '77123456', // 8 digits
        '7712345678', // 10 digits
      ]) {
        expect(
          AuthController.validatePhoneNumber(invalid, countryCode: '+967'),
          isNotNull,
          reason: 'Expected $invalid to be rejected for Yemen (+967)',
        );
      }

      // International numbers: 8 to 12 digits accepted, shorter/longer rejected
      expect(
        AuthController.validatePhoneNumber('050 123 4567', countryCode: '+966'),
        isNull,
      );
      expect(
        AuthController.validatePhoneNumber('1234567', countryCode: '+966'),
        isNotNull,
      );
      expect(
        AuthController.validatePhoneNumber('1234567890123', countryCode: '+1'),
        isNotNull,
      );

      // HTTP 429 with retryAfterSeconds
      final rateLimited = DioException(
        requestOptions: RequestOptions(path: ApiConfig.resendOtpEndpoint),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ApiConfig.resendOtpEndpoint),
          statusCode: 429,
          data: {'retryAfterSeconds': 45},
        ),
      );
      final parsed = ApiErrorHandler.handle(rateLimited);
      expect(parsed.statusCode, 429);
      expect(parsed.retryAfterSeconds, 45);
      expect(parsed.message.contains('45'), isTrue);
    },
  );

  testWidgets(
    'VerifyOtpView displays SMS destination and fallback Email button when deliveryChannel is sms',
    (WidgetTester tester) async {
      final storage = _InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      final fakeRepo = _FakeAuthRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      final controller = Get.put<AuthController>(
        AuthController(authRepository: fakeRepo),
      );
      controller.pendingEmail.value = 'merchant@cashierak.com';
      controller.pendingPhone.value = '+967 771234567';
      controller.deliveryChannel.value = 'sms';
      controller.resendSecondsLeft.value = 0;

      await tester.pumpWidget(_wrapTestApp(home: const VerifyOtpView()));
      await tester.pumpAndSettle();

      expect(find.text('+967 771234567'), findsOneWidget);
      expect(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
        findsOneWidget,
      );

      // Tap fallback button -> calls resendOtp with channel: 'email' and switches UI to email channel
      await tester.tap(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastResendChannel, 'email');
      expect(controller.deliveryChannel.value, 'email');
      expect(find.text('merchant@cashierak.com'), findsOneWidget);
      expect(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
        findsNothing,
      );

      // Clean up active 60s resend countdown timer before test finishes
      Get.delete<AuthController>(force: true);
    },
  );
}
