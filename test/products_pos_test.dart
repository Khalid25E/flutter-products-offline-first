import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/widgets/barcode_scanner_view.dart';
import 'package:product_app/core/widgets/currency_dropdown_field.dart';
import 'package:product_app/features/categories/data/repositories/category_repository.dart';
import 'package:product_app/features/categories/presentation/controllers/category_controller.dart';
import 'package:product_app/features/categories/presentation/views/categories_view.dart';
import 'package:product_app/features/invoices/data/repositories/invoice_repository.dart';
import 'package:product_app/features/pos/presentation/controllers/pos_controller.dart';
import 'package:product_app/features/pos/presentation/views/pos_view.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/products/presentation/views/products_view.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

  test('SyncStatus.fromName resolves all enum values and defaults safely', () {
    expect(SyncStatus.fromName('synced'), SyncStatus.synced);
    expect(SyncStatus.fromName('pendingCreate'), SyncStatus.pendingCreate);
    expect(SyncStatus.fromName('pendingUpdate'), SyncStatus.pendingUpdate);
    expect(SyncStatus.fromName('pendingDelete'), SyncStatus.pendingDelete);
    expect(SyncStatus.fromName('unknown'), SyncStatus.synced);
    expect(SyncStatus.fromName(null), SyncStatus.synced);
  });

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
    'PosController offline checkout saves pending invoice, deducts stock, and triggers low-stock alert',
    () async {
      final storage = InMemoryTokenStorage();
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

      final notif = InMemoryNotificationService();
      Get.put<NotificationService>(notif);

      final productLocal = InMemoryProductLocalSource();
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

      final invoiceLocal = InMemoryInvoiceLocalSource();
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

  testWidgets(
    'ProductsView respects Cashier flexible permissions (canManageProducts & canViewCostAndProfit) while keeping Delete Owner-only',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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

      final localSource = InMemoryProductLocalSource();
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
        wrapTestApp(home: const ProductsView(embedded: true)),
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
      final storage = InMemoryTokenStorage();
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

      final localSource = InMemoryProductLocalSource();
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
        wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('الشراء:'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    },
  );

  testWidgets(
    'CategoriesView dialog adds category and closes safely without dependents error',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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
        localSource: InMemoryCategoryLocalSource(),
      );
      Get.put<CategoryController>(
        CategoryController(
          repository: repo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const CategoriesView()));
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

  test(
    'PosController prevents selling out-of-stock products and exceeding available stock',
    () async {
      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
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
          localSource: InMemoryInvoiceLocalSource(),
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
      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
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
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const PosView()));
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
        wrapTestApp(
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
      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      await productLocal.upsertProduct(expiringProduct);

      final posController = PosController(
        invoiceRepository: InvoiceRepository(
          dioClient: dioClient,
          localSource: InMemoryInvoiceLocalSource(),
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

  testWidgets(
    'PosView uses Tablet Split View on wide screens (>= 720) with always-visible cart panel',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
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
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const PosView()));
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
    'PosView quick quantity dialog edits item quantity with Arabic numerals and blocks exceeding available stock',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      final water = ProductModel(
        localId: 'server_qty_1',
        serverId: 201,
        name: 'مياه صحية',
        price: 10,
        stockQuantity: 20,
        minStockAlert: 5,
        unitName: 'حبة',
        secondaryUnitName: 'كرتون',
        secondaryUnitFactor: 12,
        secondaryUnitPrice: 110,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertProduct(water);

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

      final posController = Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const PosView()));
      await tester.pumpAndSettle();

      // Add 1 piece to cart, then tap its quantity badge to open quick quantity dialog
      posController.addToCart(water);
      await tester.pumpAndSettle();

      final qtyKey = Key('cart_qty_${posController.cartItems.first.cartKey}');
      await tester.tap(find.byKey(qtyKey));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('تعديل الكمية'), findsOneWidget);

      // Exceeding stock (25 > 20) must show validation error and keep dialog open
      await tester.enterText(find.byType(TextFormField), '25');
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(posController.cartItems.first.quantity, 1);

      // Valid Arabic numerals (١٢ = 12 <= 20) updates cart cleanly
      await tester.enterText(find.byType(TextFormField), '١٢');
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(posController.cartItems.first.quantity, 12);
      expect(posController.finalTotal, 120);

      // Multi-unit check via setQuantity: 12 pieces already used -> adding carton (12) blocked (24 > 20)
      expect(posController.addToCart(water, useSecondaryUnit: true), isFalse);
      expect(posController.setQuantity(posController.cartItems.first.cartKey, 8), isTrue);
      expect(posController.addToCart(water, useSecondaryUnit: true), isTrue);
      // Now 8 pieces + 1 carton (12) = 20; trying to set carton qty to 2 must fail!
      final cartonKey = posController.cartItems
          .firstWhere((item) => item.isSecondary)
          .cartKey;
      expect(posController.setQuantity(cartonKey, 2), isFalse);

      // Flush both queued GetX error snackbar timers before test teardown
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
    },
  );

  test(
    'PosController applies quick 5% and 10% discounts, clamps custom discount to subtotal, and saves net total on checkout',
    () async {
      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      final coffee = ProductModel(
        localId: 'server_disc_1',
        serverId: 202,
        name: 'بن يمني فاخر',
        price: 100,
        costPrice: 60,
        stockQuantity: 10,
        minStockAlert: 2,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertProduct(coffee);

      final posController = PosController(
        invoiceRepository: InvoiceRepository(
          dioClient: dioClient,
          localSource: InMemoryInvoiceLocalSource(),
        ),
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
      );

      posController.addToCart(coffee);
      posController.incrementQuantity(coffee.localId); // subtotal = 200

      // 5% discount -> 10 off, net 190
      posController.applyDiscountPercent(5);
      expect(posController.effectiveDiscount, 10);
      expect(posController.finalTotal, 190);

      // 10% discount -> 20 off, net 180
      posController.applyDiscountPercent(10);
      expect(posController.effectiveDiscount, 20);
      expect(posController.finalTotal, 180);

      // Tapping 10% again clears discount
      posController.applyDiscountPercent(10);
      expect(posController.effectiveDiscount, 0);
      expect(posController.finalTotal, 200);

      // Custom discount larger than subtotal (500 > 200) must clamp to 200 (never negative total)
      posController.updateDiscount('500');
      expect(posController.effectiveDiscount, 200);
      expect(posController.finalTotal, 0);

      // Apply clean custom discount of 25 and checkout -> invoice persists discount & net total 175
      posController.updateDiscount('٢٥');
      expect(posController.effectiveDiscount, 25);
      expect(posController.finalTotal, 175);

      final result = await posController.checkout();
      expect(result, isNotNull);
      expect(result!.invoice.subtotal, 200);
      expect(result.invoice.discount, 25);
      expect(result.invoice.total, 175);
    },
  );

  testWidgets(
    'Cash tendered calculator works optionally, shows change or shortage, hides on Credit, and resets after checkout',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      final oil = ProductModel(
        localId: 'server_cash_1',
        serverId: 301,
        name: 'زيت ذرة',
        price: 340,
        stockQuantity: 10,
        minStockAlert: 2,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertProduct(oil);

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

      final posController = Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const PosView()));
      await tester.pumpAndSettle();

      posController.addToCart(oil);
      await tester.pumpAndSettle();

      // Visible in Cash mode
      final cashField = find.byKey(const Key('cash_tendered_field'));
      expect(cashField, findsOneWidget);

      // Amount >= total (500 vs 340) -> Change due 160
      await tester.enterText(cashField, '500');
      await tester.pumpAndSettle();
      expect(posController.isTenderedSufficient, isTrue);
      expect(posController.cashChangeDue, 160);
      expect(find.text('الباقي للعميل: 160 ر.ي'), findsOneWidget);

      // Amount < total with Arabic digits (٣٠٠ = 300 vs 340) -> Shortage 40
      await tester.enterText(cashField, '٣٠٠');
      await tester.pumpAndSettle();
      expect(posController.isTenderedShort, isTrue);
      expect(posController.cashShortageDue, 40);
      expect(find.text('المبلغ المستلم أقل من الإجمالي بـ 40 ر.ي'), findsOneWidget);

      // Switch to Credit -> cash tendered field disappears completely
      posController.setPaymentMethod('Credit');
      await tester.pumpAndSettle();
      expect(cashField, findsNothing);

      // Switch back to Cash with empty field -> optional checkout succeeds cleanly
      posController.setPaymentMethod('Cash');
      await tester.pumpAndSettle();
      expect(posController.hasTenderedInput, isFalse);

      final checkoutResult = await posController.checkout();
      await tester.pumpAndSettle();
      expect(checkoutResult, isNotNull);
      expect(checkoutResult!.invoice.total, 340);
      expect(posController.tenderedAmount.value, isNull);
    },
  );

  testWidgets(
    'Hold/Park cart parks active cart, safely swaps on restore when current cart is non-empty, and deletes held carts cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      final itemA = ProductModel(
        localId: 'server_hold_a',
        serverId: 401,
        name: 'عسل سدر',
        price: 100,
        stockQuantity: 10,
        minStockAlert: 2,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      final itemB = ProductModel(
        localId: 'server_hold_b',
        serverId: 402,
        name: 'حليب مجفف',
        price: 50,
        stockQuantity: 10,
        minStockAlert: 2,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertAll([itemA, itemB]);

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

      final posController = Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const PosView()));
      await tester.pumpAndSettle();

      // 1) Add 2x itemA (200) and hold the cart
      posController.addToCart(itemA);
      posController.incrementQuantity(itemA.localId);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pos_hold_cart_btn')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(posController.cartItems, isEmpty);
      expect(posController.heldCarts.length, 1);
      expect(find.byKey(const Key('pos_held_carts_btn')), findsOneWidget);

      // 2) Add 1x itemB (50) into current cart, then restore held cart A -> safe swap!
      posController.addToCart(itemB);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pos_held_carts_btn')));
      await tester.pumpAndSettle();
      expect(find.text('الفواتير المعلقة'), findsOneWidget);

      await tester.tap(find.text('استرجاع'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Active cart now has 2x itemA (200), and itemB (50) was safely parked in heldCarts!
      expect(posController.cartItems.length, 1);
      expect(posController.cartItems.first.product.name, 'عسل سدر');
      expect(posController.cartItems.first.quantity, 2);
      expect(posController.heldCarts.length, 1);
      expect(posController.heldCarts.first.items.first.product.name, 'حليب مجفف');

      // 3) Delete remaining held cart from bottom sheet
      await tester.tap(find.byKey(const Key('pos_held_carts_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();
      expect(posController.heldCarts, isEmpty);
      expect(find.text('لا توجد فواتير معلقة حالياً.'), findsOneWidget);
    },
  );

  testWidgets(
    'BarcodeScannerView continuous scan mode adds multiple consecutive barcodes without closing and returns on Done',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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

      final productLocal = InMemoryProductLocalSource();
      await productLocal.upsertAll([
        ProductModel(
          localId: 'server_scan_1',
          serverId: 501,
          name: 'شاي عدني',
          price: 30,
          stockQuantity: 10,
          minStockAlert: 2,
          barcode: '111000',
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        ),
        ProductModel(
          localId: 'server_scan_2',
          serverId: 502,
          name: 'بسكويت مالح',
          price: 15,
          stockQuantity: 10,
          minStockAlert: 2,
          barcode: '222000',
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

      final posController = Get.put<PosController>(
        PosController(
          invoiceRepository: InvoiceRepository(
            dioClient: dioClient,
            localSource: InMemoryInvoiceLocalSource(),
          ),
          productLocalSource: productLocal,
          tokenStorage: storage,
          network: network,
        ),
      );

      final barcodeStream = StreamController<String>();
      addTearDown(barcodeStream.close);

      await tester.pumpWidget(
        wrapTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BarcodeScannerView(
                          enableContinuousMode: true,
                          initialContinuousMode: true,
                          initialCartCount: posController.totalItemsCount,
                          onContinuousScan: posController.scanBarcodeContinuous,
                          debugBarcodeStream: barcodeStream.stream,
                        ),
                      ),
                    );
                  },
                  child: const Text('OPEN_SCANNER'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('OPEN_SCANNER'));
      await tester.pumpAndSettle();
      expect(find.byType(BarcodeScannerView), findsOneWidget);

      // Scan first barcode -> stays open, adds product 1
      barcodeStream.add('111000');
      await tester.pumpAndSettle();
      expect(find.byType(BarcodeScannerView), findsOneWidget);
      expect(posController.totalItemsCount, 1);
      expect(find.textContaining('شاي عدني'), findsOneWidget);
      expect(find.text('السلة: 1'), findsOneWidget);

      // Immediate duplicate of same barcode within 900ms is debounced
      barcodeStream.add('111000');
      await tester.pumpAndSettle();
      expect(posController.totalItemsCount, 1);

      // Scan second distinct barcode -> stays open, adds product 2
      barcodeStream.add('222000');
      await tester.pumpAndSettle();
      expect(find.byType(BarcodeScannerView), findsOneWidget);
      expect(posController.totalItemsCount, 2);
      expect(find.textContaining('بسكويت مالح'), findsOneWidget);
      expect(find.text('السلة: 2'), findsOneWidget);

      // Tap Done button -> returns cleanly to host screen
      await tester.tap(find.byKey(const Key('continuous_scan_done_btn')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(BarcodeScannerView), findsNothing);
      expect(find.text('OPEN_SCANNER'), findsOneWidget);
      expect(posController.cartItems.length, 2);
    },
  );

  testWidgets(
    'ProductsView & ProductController progressively paginate 40 -> 80 on scroll while debounced search finds items across full catalog',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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

      final localSource = InMemoryProductLocalSource();
      final catalog = List<ProductModel>.generate(
        95,
        (i) => ProductModel(
          localId: 'server_bulk_${i + 1}',
          serverId: i + 1,
          name: 'منتج رقم ${i + 1}',
          price: 10 + i.toDouble(),
          stockQuantity: 10,
          minStockAlert: 2,
          barcode: 'BC${1000 + i + 1}',
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime(2026, 1, 1),
        ),
      );
      await localSource.upsertAll(catalog);

      final productController = Get.put<ProductController>(
        ProductController(
          productRepository: ProductRepository(
            dioClient: dioClient,
            localSource: localSource,
          ),
          tokenStorage: storage,
          network: network,
        ),
      );
      await productController.fetchProducts(showLoader: false);

      // Initially shows only 40 items even though 95 exist
      expect(productController.products.length, 95);
      expect(productController.visibleProducts.length, 40);
      expect(productController.hasMoreProducts, isTrue);

      await tester.pumpWidget(
        wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      // Scroll down near the bottom to trigger infinite scroll (+40 -> 80)
      final listViewFinder = find.byType(ListView).last;
      await tester.drag(listViewFinder, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(productController.visibleProducts.length, greaterThanOrEqualTo(80));

      // Search with 250ms debounce finds item #95 across the ENTIRE catalog!
      productController.updateSearch('منتج رقم 95');
      // Still debouncing before 250ms
      expect(productController.searchQuery.value, isEmpty);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(productController.searchQuery.value, 'منتج رقم 95');
      expect(productController.filteredProducts.length, 1);
      expect(productController.visibleProducts.length, 1);
      expect(productController.visibleProducts.first.name, 'منتج رقم 95');

      // Clean up controller timers
      productController.clearSearch();
      await tester.pumpAndSettle();
    },
  );
}
