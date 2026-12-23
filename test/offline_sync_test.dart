import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:hive_flutter/hive_flutter.dart';

import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/features/categories/data/datasources/hive_category_local_source.dart';
import 'package:product_app/features/categories/data/models/category_model.dart';
import 'package:product_app/features/expenses/data/repositories/expense_repository.dart';
import 'package:product_app/features/expenses/presentation/controllers/expense_controller.dart';
import 'package:product_app/features/expenses/presentation/views/expenses_view.dart';
import 'package:product_app/features/invoices/data/datasources/hive_invoice_local_source.dart';
import 'package:product_app/features/invoices/data/models/invoice_model.dart';
import 'package:product_app/features/notifications/presentation/views/notification_center_view.dart';
import 'package:product_app/features/products/data/datasources/hive_product_local_source.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/purchases/data/models/purchase_model.dart';
import 'package:product_app/features/purchases/data/repositories/purchase_repository.dart';
import 'package:product_app/features/purchases/presentation/controllers/purchase_controller.dart';
import 'package:product_app/features/purchases/presentation/views/purchases_view.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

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
    'PurchaseRepository and ExpenseRepository support Offline-First pending queue and local stock increase',
    () async {
      final storage = InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
      );
      final dioClient = DioClient(tokenStorage: storage);

      final productLocal = InMemoryProductLocalSource();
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

  testWidgets(
    'ExpensesView saves expense with title and Arabic-digit amount only when optional category and notes are blank',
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

      await tester.pumpWidget(wrapTestApp(home: const ExpensesView()));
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

      await tester.pumpWidget(wrapTestApp(home: const PurchasesView()));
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
    'NotificationService persists alerts across reload, deduplicates and resolves restocked items, and NotificationCenterView confirms before clearing',
    (WidgetTester tester) async {
      final service = NotificationService(
        enableNativePlugin: false,
        useMemoryStore: true,
      );
      await service.init();
      Get.put<NotificationService>(service);

      // Add low-stock alert and sync alert
      await service.notifyLowStock(
        productName: 'زبادي',
        stockQuantity: 2,
        productKey: 'prod_1',
      );
      await service.notifySyncComplete(syncedChangesCount: 3);
      expect(service.notifications.length, 2);

      // Updating same product low-stock alert deduplicates in place instead of spamming
      await service.notifyLowStock(
        productName: 'زبادي',
        stockQuantity: 1,
        productKey: 'prod_1',
      );
      expect(service.notifications.length, 2);
      expect(service.notifications.first.body.contains('1'), isTrue);

      // Simulate app restart / memory wipe -> reloadFromStorage restores persisted notifications!
      service.notifications.clear();
      expect(service.notifications, isEmpty);
      await service.reloadFromStorage();
      expect(service.notifications.length, 2);

      // Resolving restocked product removes ONLY that low-stock alert while keeping sync alert
      await service.resolveLowStockAlert(
        productName: 'زبادي',
        productKey: 'prod_1',
      );
      expect(service.notifications.length, 1);
      expect(service.notifications.first.type, AppNotificationType.syncComplete);

      // Open NotificationCenterView: tapping clear requires confirmation dialog
      await tester.pumpWidget(wrapTestApp(home: const NotificationCenterView()));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      // Cancelling preserves notifications
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(service.notifications.length, 1);

      // Confirming clears notifications cleanly
      await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(service.notifications, isEmpty);
    },
  );
}
