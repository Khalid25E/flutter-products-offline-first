import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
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
}
