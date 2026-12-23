import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/localization/app_translations.dart';
import 'package:product_app/core/services/app_settings_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/core/widgets/global_connection_banner.dart';
import 'package:product_app/features/auth/data/models/auth_response_model.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/categories/data/datasources/category_local_source.dart';
import 'package:product_app/features/categories/data/models/category_model.dart';
import 'package:product_app/features/dashboard/data/models/dashboard_summary_model.dart';
import 'package:product_app/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:product_app/features/invoices/data/datasources/invoice_local_source.dart';
import 'package:product_app/features/invoices/data/models/invoice_model.dart';
import 'package:product_app/features/products/data/datasources/product_local_source.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/settings/data/repositories/store_settings_repository.dart';

void configureGetTestLifecycle() {
  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('ar');
  });

  tearDown(() {
    Get.locale = const Locale('ar');
    Get.reset();
  });
}

class InMemoryTokenStorage extends GetxService implements TokenStorageService {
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

class InMemorySettingsService extends GetxService
    implements AppSettingsService {
  @override
  final RxBool isDarkMode = false.obs;

  @override
  final RxString languageCode = 'ar'.obs;

  @override
  final RxBool hasSeenOnboardingObs = false.obs;

  @override
  bool get hasSeenOnboarding => hasSeenOnboardingObs.value;

  @override
  Future<void> setHasSeenOnboarding(bool seen) async {
    hasSeenOnboardingObs.value = seen;
  }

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

class InMemoryNotificationService extends GetxService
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
    String? productKey,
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
        productKey: productKey,
      ),
    );
  }

  @override
  Future<void> resolveLowStockAlert({
    required String productName,
    String? productKey,
  }) async {
    notifications.removeWhere(
      (item) =>
          item.type == AppNotificationType.lowStock &&
          ((productKey != null && item.productKey == productKey) ||
              item.body.contains(productName)),
    );
  }

  @override
  Future<void> reloadFromStorage() async {}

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

class InMemoryDashboardRepository implements DashboardRepository {
  InMemoryDashboardRepository([this._cached]);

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

class InMemoryProductLocalSource implements ProductLocalSource {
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

class InMemoryCategoryLocalSource implements CategoryLocalSource {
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

class InMemoryInvoiceLocalSource implements InvoiceLocalSource {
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

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository({
    required super.dioClient,
    required super.tokenStorage,
  });

  String? lastResendChannel;
  int registerCallCount = 0;
  String? lastRegisteredEmail;

  @override
  Future<OtpActionResponse> register({
    required String email,
    required String password,
    String? fullName,
    String? storeName,
    String? currency,
    String? countryCode,
    String? phoneNumber,
  }) async {
    registerCallCount++;
    lastRegisteredEmail = email;
    return const OtpActionResponse(
      devOtp: '123456',
      deliveryChannel: 'sms',
    );
  }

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

class FakeStoreSettingsRepository extends StoreSettingsRepository {
  FakeStoreSettingsRepository({
    required super.dioClient,
    required super.tokenStorage,
  });

  String? deletedWithPassword;

  @override
  Future<void> deleteAccount({required String password}) async {
    deletedWithPassword = password;
  }
}

Widget wrapTestApp({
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
