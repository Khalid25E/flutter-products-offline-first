import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/database/app_database.dart';
import 'core/network/dio_client.dart';
import 'core/network/network_service.dart';
import 'core/routes/app_pages.dart';
import 'core/storage/token_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/global_connection_banner.dart';
import 'features/products/data/datasources/drift_product_local_source.dart';
import 'features/products/data/datasources/hive_product_local_source.dart';
import 'features/products/data/datasources/product_local_source.dart';

const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();

  final tokenStorage = Get.put(TokenStorageService(), permanent: true);
  Get.put(DioClient(tokenStorage: tokenStorage), permanent: true);
  Get.put(NetworkService(), permanent: true);

  if (useHiveStorage) {
    await Hive.initFlutter();
    Get.put<ProductLocalSource>(HiveProductLocalSource(), permanent: true);
  } else {
    final appDatabase = Get.put<AppDatabase>(AppDatabase(), permanent: true);
    Get.put<ProductLocalSource>(
      DriftProductLocalSource(appDatabase),
      permanent: true,
    );
  }

  runApp(const ProductApp());
}

class ProductApp extends StatelessWidget {
  const ProductApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'إدارة المنتجات',
      theme: AppTheme.lightTheme,
      locale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: GlobalConnectionBanner(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
    );
  }
}
