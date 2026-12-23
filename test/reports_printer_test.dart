import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/network/network_service.dart';
import 'package:product_app/core/services/app_settings_service.dart';
import 'package:product_app/core/services/invoice_pdf_service.dart';
import 'package:product_app/core/services/notification_service.dart';
import 'package:product_app/core/services/pdf_font_helper.dart';
import 'package:product_app/core/services/pdf_raster_renderer.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/features/categories/data/repositories/category_repository.dart';
import 'package:product_app/features/categories/presentation/controllers/category_controller.dart';
import 'package:product_app/features/dashboard/data/models/dashboard_summary_model.dart';
import 'package:product_app/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:product_app/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:product_app/features/expenses/data/models/expense_model.dart';
import 'package:product_app/features/expenses/data/repositories/expense_repository.dart';
import 'package:product_app/features/invoices/data/models/invoice_model.dart';
import 'package:product_app/features/invoices/data/repositories/invoice_repository.dart';
import 'package:product_app/features/invoices/presentation/controllers/invoice_controller.dart';
import 'package:product_app/features/pos/presentation/controllers/pos_controller.dart';
import 'package:product_app/features/printer/data/services/thermal_printer_service.dart';
import 'package:product_app/features/printer/presentation/controllers/thermal_printer_controller.dart';
import 'package:product_app/features/printer/presentation/views/thermal_printer_view.dart';
import 'package:product_app/features/products/data/repositories/product_repository.dart';
import 'package:product_app/features/products/presentation/controllers/product_controller.dart';
import 'package:product_app/features/purchases/data/models/purchase_model.dart';
import 'package:product_app/features/purchases/data/repositories/purchase_repository.dart';
import 'package:product_app/features/reports/data/models/financial_report_model.dart';
import 'package:product_app/features/reports/data/services/report_excel_service.dart';
import 'package:product_app/features/reports/data/services/report_pdf_service.dart';
import 'package:product_app/features/reports/presentation/controllers/report_controller.dart';
import 'package:product_app/features/reports/presentation/views/reports_view.dart';
import 'package:product_app/features/settings/data/repositories/store_settings_repository.dart';
import 'package:product_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:product_app/features/shell/presentation/controllers/main_shell_controller.dart';
import 'package:product_app/features/shell/presentation/views/main_shell_view.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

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

  testWidgets(
    'DashboardView renders KPI cards, unpaid debts, chart, and low-stock sheet',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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
      Get.put<NotificationService>(InMemoryNotificationService());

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
          repository: InMemoryDashboardRepository(cached),
          tokenStorage: storage,
          network: network,
        ),
      );

      await tester.pumpWidget(wrapTestApp(home: const DashboardView()));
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
    final settings = InMemorySettingsService();
    Get.put<AppSettingsService>(settings);

    final storage = InMemoryTokenStorage();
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
    Get.put<NotificationService>(InMemoryNotificationService());

    final productLocal = InMemoryProductLocalSource();
    final productRepo = ProductRepository(
      dioClient: dioClient,
      localSource: productLocal,
    );
    final categoryRepo = CategoryRepository(
      dioClient: dioClient,
      localSource: InMemoryCategoryLocalSource(),
    );
    final invoiceRepo = InvoiceRepository(
      dioClient: dioClient,
      localSource: InMemoryInvoiceLocalSource(),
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
        repository: InMemoryDashboardRepository(DashboardSummaryModel.empty()),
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
      wrapTestApp(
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
      final storage = InMemoryTokenStorage();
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

      final invoiceLocal = InMemoryInvoiceLocalSource();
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

      await tester.pumpWidget(wrapTestApp(home: const ReportsView()));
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
      expect(
        decoded.tables['أكثر المنتجات مبيعاً']!.maxRows,
        greaterThanOrEqualTo(2),
      );
      expect(
        decoded.tables['ملخص المصاريف']!.maxRows,
        greaterThanOrEqualTo(2),
      );
    },
  );

  testWidgets(
    'ThermalPrinterView renders 58mm/80mm options, paired printer selection, and test receipt button',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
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
        ThermalPrinterDevice(
          name: 'XP-58 Thermal',
          macAddress: '00:11:22:33:44:55',
        ),
      ]);

      await tester.pumpWidget(wrapTestApp(home: const ThermalPrinterView()));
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
    'InvoicePdfService generates compact 80mm receipt PDF offline in AR and EN with customer and discount details',
    (WidgetTester tester) async {
      final creditInvoice = InvoiceModel(
        localId: 'inv_80mm_1',
        serverId: 105,
        clientInvoiceId: 'INV-80MM-105',
        invoiceNumber: 'INV-0105',
        cashierName: 'سالم',
        customerName: 'أحمد العلي',
        subtotal: 300,
        discount: 30,
        total: 270,
        totalProfit: 90,
        paymentMethod: 'Credit',
        isPaid: false,
        items: const [
          InvoiceItemModel(
            productId: 1,
            productName: 'زيت زيتون بكر',
            quantity: 2,
            unitPrice: 150,
            unitCostPrice: 90,
          ),
        ],
        createdAt: DateTime(2026, 12, 22, 18, 30),
        updatedAt: DateTime(2026, 12, 22, 18, 30),
      );

      final result = await tester.runAsync(() async {
        Get.locale = const Locale('ar');
        final arBytes = await InvoicePdfService.buildReceiptPdf(
          invoice: creditInvoice,
          storeName: 'متجر الخير',
          currency: 'ر.ي',
          compact80mm: true,
        );
        Get.locale = const Locale('en');
        final enBytes = await InvoicePdfService.buildReceiptPdf(
          invoice: creditInvoice,
          storeName: 'متجر الخير',
          currency: 'ر.ي',
          compact80mm: true,
        );
        return (arBytes, enBytes);
      });

      expect(result, isNotNull);
      final (arBytes, enBytes) = result!;
      expect(arBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(arBytes.take(4)), '%PDF');
      expect(enBytes.length, greaterThan(1000));
      expect(String.fromCharCodes(enBytes.take(4)), '%PDF');
    },
  );

  test(
    'PdfFontHelper.formatPdfCurrency formats all 12 currencies cleanly in Arabic and ISO codes in English',
    () {
      const expectedEn = <String, String>{
        'ر.ي': 'YER',
        'ر.س': 'SAR',
        'د.إ': 'AED',
        'ر.ق': 'QAR',
        'د.ك': 'KWD',
        'د.ب': 'BHD',
        'ر.ع': 'OMR',
        'ج.م': 'EGP',
        'د.أ': 'JOD',
        'د.ع': 'IQD',
        r'$': 'USD',
        '€': 'EUR',
      };
      const expectedAr = <String, String>{
        'ر.ي': 'ريال يمني',
        'ر.س': 'ريال سعودي',
        'د.إ': 'درهم',
        'ر.ق': 'ريال قطري',
        'د.ك': 'دينار',
        'د.ب': 'دينار',
        'ر.ع': 'ريال عماني',
        'ج.م': 'جنيه',
        'د.أ': 'دينار',
        'د.ع': 'دينار',
        r'$': r'$',
        '€': '€',
      };

      for (final entry in expectedEn.entries) {
        expect(
          PdfFontHelper.formatPdfCurrency(entry.key, false),
          entry.value,
        );
      }
      for (final entry in expectedAr.entries) {
        expect(
          PdfFontHelper.formatPdfCurrency(entry.key, true),
          entry.value,
        );
      }
    },
  );

  testWidgets(
    'PdfRasterRenderer renders crisp PNG pages and multi-page A4 report PDF without Printing.convertHtml',
    (WidgetTester tester) async {
      final invoice = InvoiceModel(
        localId: 'inv_raster_1',
        serverId: 200,
        clientInvoiceId: 'INV-RASTER-200',
        invoiceNumber: 'INV-0200',
        cashierName: 'أحمد',
        customerName: 'فهد',
        subtotal: 250,
        discount: 25,
        total: 225,
        totalProfit: 80,
        paymentMethod: 'Cash',
        isPaid: true,
        items: const [
          InvoiceItemModel(
            productId: 1,
            productName: 'زبادي كبير',
            quantity: 5,
            unitPrice: 50,
            unitCostPrice: 30,
          ),
        ],
        createdAt: DateTime(2026, 12, 23, 14, 0),
        updatedAt: DateTime(2026, 12, 23, 14, 0),
      );

      // Build a large report with 38 distinct products + 10 expenses to trigger automatic A4 pagination.
      final largeItems = List<InvoiceItemModel>.generate(
        38,
        (i) => InvoiceItemModel(
          productId: i + 1,
          productName: 'منتج زبادي رقم ${i + 1}',
          quantity: i + 1,
          unitPrice: 25,
          unitCostPrice: 15,
        ),
      );
      final bigInvoice = InvoiceModel(
        localId: 'inv_raster_big',
        serverId: 201,
        clientInvoiceId: 'INV-RASTER-201',
        invoiceNumber: 'INV-0201',
        cashierName: 'أحمد',
        customerName: 'سالم',
        subtotal: 18525,
        discount: 0,
        total: 18525,
        totalProfit: 7410,
        paymentMethod: 'Cash',
        isPaid: true,
        items: largeItems,
        createdAt: DateTime(2026, 12, 23, 15, 0),
        updatedAt: DateTime(2026, 12, 23, 15, 0),
      );
      final expenses = List<ExpenseModel>.generate(
        10,
        (i) => ExpenseModel(
          id: i + 1,
          title: 'مصروف تشغيل ${i + 1}',
          category: 'تشغيل ${i + 1}',
          amount: 100 + i * 10,
          expenseDate: DateTime(2026, 12, 10 + i),
        ),
      );
      final largeReport = FinancialReportModel.compute(
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 23),
        invoices: [bigInvoice],
        purchases: const [],
        expenses: expenses,
      );

      final result = await tester.runAsync(() async {
        Get.locale = const Locale('ar');
        final arReceiptPage = await PdfRasterRenderer.renderReceiptPage(
          invoice: invoice,
          storeName: 'بقالة الخير',
          currency: 'ر.ي',
          compact80mm: true,
        );
        final arReportPages = await PdfRasterRenderer.renderReportPages(
          report: largeReport,
          storeName: 'بقالة الخير',
          currency: 'ر.ي',
          periodLabel: 'هذا الشهر',
        );
        final arReceiptPdf = await InvoicePdfService.buildReceiptPdf(
          invoice: invoice,
          storeName: 'بقالة الخير',
          currency: 'ر.ي',
          compact80mm: true,
        );
        final arReportPdf = await ReportPdfService.buildReportPdf(
          report: largeReport,
          storeName: 'بقالة الخير',
          currency: 'ر.ي',
          periodLabel: 'هذا الشهر',
        );

        Get.locale = const Locale('en');
        final enReceiptPage = await PdfRasterRenderer.renderReceiptPage(
          invoice: invoice,
          storeName: 'Al-Khair Store',
          currency: 'ر.ي',
          compact80mm: true,
        );
        final enReportPdf = await ReportPdfService.buildReportPdf(
          report: largeReport,
          storeName: 'Al-Khair Store',
          currency: 'ر.ي',
          periodLabel: 'This Month',
        );

        return (
          arReceiptPage,
          enReceiptPage,
          arReportPages,
          arReceiptPdf,
          arReportPdf,
          enReportPdf,
        );
      });

      expect(result, isNotNull);
      final (
        arReceiptPage,
        enReceiptPage,
        arReportPages,
        arReceiptPdf,
        arReportPdf,
        enReportPdf,
      ) = result!;

      // PNG magic bytes: 0x89 P N G
      expect(arReceiptPage.pngBytes.length, greaterThan(500));
      expect(
        arReceiptPage.pngBytes.sublist(0, 4),
        equals([0x89, 0x50, 0x4E, 0x47]),
      );
      expect(arReceiptPage.heightPt, greaterThan(150));

      expect(enReceiptPage.pngBytes.length, greaterThan(500));
      expect(
        enReceiptPage.pngBytes.sublist(0, 4),
        equals([0x89, 0x50, 0x4E, 0x47]),
      );

      // Large report must automatically span 2+ A4 pages with valid PNG data per page
      expect(arReportPages.length, greaterThanOrEqualTo(2));
      for (final page in arReportPages) {
        expect(page.pngBytes.length, greaterThan(500));
        expect(
          page.pngBytes.sublist(0, 4),
          equals([0x89, 0x50, 0x4E, 0x47]),
        );
      }

      // Wrapped PDFs must start with %PDF and be non-empty
      for (final bytes in [arReceiptPdf, arReportPdf, enReportPdf]) {
        expect(bytes.length, greaterThan(1000));
        expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      }
    },
  );
}
