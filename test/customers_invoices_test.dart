import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/config/api_config.dart';
import 'package:product_app/core/network/api_error_handler.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/features/customers/data/models/customer_model.dart';
import 'package:product_app/features/customers/data/repositories/customer_repository.dart';
import 'package:product_app/features/customers/presentation/controllers/customer_controller.dart';
import 'package:product_app/features/customers/presentation/views/customers_view.dart';
import 'package:product_app/features/invoices/data/models/invoice_model.dart';
import 'package:product_app/features/invoices/data/repositories/invoice_repository.dart';
import 'package:product_app/features/invoices/presentation/controllers/invoice_controller.dart';
import 'package:product_app/features/invoices/presentation/views/invoices_view.dart';
import 'package:product_app/features/pos/presentation/controllers/pos_controller.dart';
import 'package:product_app/features/products/data/models/product_model.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/products/presentation/views/products_view.dart';
import 'package:product_app/features/settings/presentation/controllers/settings_controller.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

  testWidgets(
    'InvoicesView empty state displays explanatory subtitle and ProductsView shows labeled Categories button',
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

      final invoiceRepo = InvoiceRepository(
        dioClient: dioClient,
        localSource: InMemoryInvoiceLocalSource(),
      );
      Get.put<InvoiceController>(
        InvoiceController(
          repository: invoiceRepo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const InvoicesView()));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'ستظهر الفواتير هنا تلقائياً بعد إتمام أول عملية بيع من نقطة البيع.',
        ),
        findsOneWidget,
      );

      final productRepo = ProductRepository(
        dioClient: dioClient,
        localSource: InMemoryProductLocalSource(),
      );
      Get.put<ProductController>(
        ProductController(
          productRepository: productRepo,
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(
        wrapTestApp(home: const ProductsView(embedded: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('الأقسام'), findsOneWidget);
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
      final storage = InMemoryTokenStorage();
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

      await tester.pumpWidget(wrapTestApp(home: const CustomersView()));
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

      final localSource = InMemoryInvoiceLocalSource();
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

      await tester.pumpWidget(wrapTestApp(home: const InvoicesView()));
      await tester.pumpAndSettle();

      expect(find.text('مرتجع جزئي'), findsOneWidget);
      expect(find.textContaining('المسدّد: 250 / المتبقي: 250'), findsOneWidget);
    },
  );

  test(
    'CustomerRepository offline cache serves CustomerController & PosController offline and clears on logout without touching app_settings_box',
    () async {
      final settings = InMemorySettingsService();
      await settings.setDarkMode(true);
      await settings.setHasSeenOnboarding(true);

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

      final customerRepo = CustomerRepository(
        dioClient: dioClient,
        useMemoryStore: true,
      );
      Get.put<CustomerRepository>(customerRepo);

      await customerRepo.saveCachedCustomers([
        CustomerModel(
          id: 44,
          name: 'فهد العمودي',
          phone: '967771234567',
          createdAt: DateTime(2026, 12, 1),
          totalCredit: 500,
          totalPaid: 100,
          remainingDebt: 400,
          unpaidInvoicesCount: 1,
        ),
      ]);

      // 1) CustomerController loads cached customers offline without error
      final customerController = CustomerController(
        repository: customerRepo,
        tokenStorage: storage,
        network: network,
      );
      await customerController.fetchCustomers();
      expect(customerController.customers.length, 1);
      expect(customerController.customers.first.name, 'فهد العمودي');
      expect(customerController.errorMessage.value, isEmpty);

      // 2) PosController loads cached customers offline and links customerId on credit checkout
      final productLocal = InMemoryProductLocalSource();
      final item = ProductModel(
        localId: 'server_c_1',
        serverId: 5,
        name: 'دقيق أبيض',
        price: 80,
        stockQuantity: 10,
        minStockAlert: 2,
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await productLocal.upsertProduct(item);

      final posController = PosController(
        invoiceRepository: InvoiceRepository(
          dioClient: dioClient,
          localSource: InMemoryInvoiceLocalSource(),
        ),
        productLocalSource: productLocal,
        tokenStorage: storage,
        network: network,
        customerRepository: customerRepo,
      );
      posController.addToCart(item);
      posController.setPaymentMethod('Credit');
      expect(posController.customers.length, 1);
      posController.selectCustomer(posController.customers.first);

      final checkoutResult = await posController.checkout();
      expect(checkoutResult, isNotNull);
      expect(checkoutResult!.syncedWithServer, isFalse);
      expect(checkoutResult.invoice.customerId, 44);
      expect(checkoutResult.invoice.customerName, 'فهد العمودي');

      // 3) Logout clears offline customers cache while preserving theme & onboarding preferences
      final settingsController = SettingsController(
        repository: FakeStoreSettingsRepository(
          dioClient: dioClient,
          tokenStorage: storage,
        ),
        tokenStorage: storage,
        appSettings: settings,
      );
      await settingsController.logout();

      expect(customerRepo.getCachedCustomers(), isEmpty);
      expect(settings.isDarkMode.value, isTrue);
      expect(settings.hasSeenOnboarding, isTrue);
    },
  );
}
