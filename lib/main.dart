import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/database/app_database.dart';
import 'core/localization/app_translations.dart';
import 'core/network/dio_client.dart';
import 'core/network/network_service.dart';
import 'core/routes/app_pages.dart';
import 'core/services/app_settings_service.dart';
import 'core/services/notification_service.dart';
import 'core/storage/token_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/global_connection_banner.dart';
import 'features/categories/data/datasources/category_local_source.dart';
import 'features/categories/data/datasources/drift_category_local_source.dart';
import 'features/categories/data/datasources/hive_category_local_source.dart';
import 'features/customers/data/repositories/customer_repository.dart';
import 'features/dashboard/data/repositories/dashboard_repository.dart';
import 'features/expenses/data/repositories/expense_repository.dart';
import 'features/invoices/data/datasources/drift_invoice_local_source.dart';
import 'features/invoices/data/datasources/hive_invoice_local_source.dart';
import 'features/invoices/data/datasources/invoice_local_source.dart';
import 'features/products/data/datasources/drift_product_local_source.dart';
import 'features/products/data/datasources/hive_product_local_source.dart';
import 'features/products/data/datasources/product_local_source.dart';
import 'features/purchases/data/repositories/purchase_repository.dart';

const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await AppSettingsService.initStorage();
  await DashboardRepository.initStorage();
  await CustomerRepository.initStorage();
  await PurchaseRepository.initStorage();
  await ExpenseRepository.initStorage();
  await NotificationService.initStorage();

  final settingsService = Get.put(AppSettingsService(), permanent: true);
  final tokenStorage = Get.put(TokenStorageService(), permanent: true);
  Get.put(DioClient(tokenStorage: tokenStorage), permanent: true);
  Get.put(NetworkService(), permanent: true);

  final notificationService = await NotificationService().init();
  Get.put<NotificationService>(notificationService, permanent: true);

  if (useHiveStorage) {
    await Hive.initFlutter();
    Get.put<ProductLocalSource>(HiveProductLocalSource(), permanent: true);
    Get.put<CategoryLocalSource>(HiveCategoryLocalSource(), permanent: true);
    Get.put<InvoiceLocalSource>(HiveInvoiceLocalSource(), permanent: true);
  } else {
    final appDatabase = Get.put<AppDatabase>(AppDatabase(), permanent: true);
    Get.put<ProductLocalSource>(
      DriftProductLocalSource(appDatabase),
      permanent: true,
    );
    Get.put<CategoryLocalSource>(
      DriftCategoryLocalSource(appDatabase),
      permanent: true,
    );
    Get.put<InvoiceLocalSource>(
      DriftInvoiceLocalSource(appDatabase),
      permanent: true,
    );
  }

  runApp(ProductApp(settings: settingsService));
}

class ProductApp extends StatelessWidget {
  const ProductApp({
    super.key,
    required this.settings,
  });

  final AppSettingsService settings;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'كاشيرك',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      translations: AppTranslations(),
      locale: settings.locale,
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Obx(
          () => AnimatedTheme(
            data: settings.isDarkMode.value ? AppTheme.dark : AppTheme.light,
            duration: const Duration(milliseconds: 100),
            child: GlobalConnectionBanner(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
    );
  }
}
