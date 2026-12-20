import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/services/app_settings_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../categories/presentation/bindings/category_binding.dart';
import '../../../customers/data/repositories/customer_repository.dart';
import '../../../dashboard/data/repositories/dashboard_repository.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../expenses/data/repositories/expense_repository.dart';
import '../../../invoices/data/datasources/invoice_local_source.dart';
import '../../../invoices/data/repositories/invoice_repository.dart';
import '../../../invoices/presentation/controllers/invoice_controller.dart';
import '../../../pos/presentation/controllers/pos_controller.dart';
import '../../../products/data/datasources/product_local_source.dart';
import '../../../products/data/repositories/product_repository.dart';
import '../../../products/presentation/bindings/product_binding.dart';
import '../../../purchases/data/repositories/purchase_repository.dart';
import '../../../settings/data/repositories/store_settings_repository.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../controllers/main_shell_controller.dart';

class MainShellBinding extends Bindings {
  @override
  void dependencies() {
    ProductBinding().dependencies();
    CategoryBinding().dependencies();

    if (!Get.isRegistered<DashboardRepository>()) {
      Get.lazyPut<DashboardRepository>(
        () => DashboardRepository(dioClient: Get.find<DioClient>()),
      );
    }

    if (!Get.isRegistered<DashboardController>()) {
      Get.lazyPut<DashboardController>(
        () => DashboardController(
          repository: Get.find<DashboardRepository>(),
          tokenStorage: Get.find<TokenStorageService>(),
          network: Get.find<NetworkService>(),
        ),
      );
    }

    if (!Get.isRegistered<InvoiceRepository>()) {
      Get.lazyPut<InvoiceRepository>(
        () => InvoiceRepository(
          dioClient: Get.find<DioClient>(),
          localSource: Get.find<InvoiceLocalSource>(),
        ),
      );
    }

    if (!Get.isRegistered<InvoiceController>()) {
      Get.lazyPut<InvoiceController>(
        () => InvoiceController(
          repository: Get.find<InvoiceRepository>(),
          tokenStorage: Get.find<TokenStorageService>(),
          network: Get.find<NetworkService>(),
        ),
      );
    }

    if (!Get.isRegistered<CustomerRepository>()) {
      Get.lazyPut<CustomerRepository>(
        () => CustomerRepository(dioClient: Get.find<DioClient>()),
      );
    }

    if (!Get.isRegistered<PurchaseRepository>()) {
      Get.lazyPut<PurchaseRepository>(
        () => PurchaseRepository(dioClient: Get.find<DioClient>()),
      );
    }

    if (!Get.isRegistered<ExpenseRepository>()) {
      Get.lazyPut<ExpenseRepository>(
        () => ExpenseRepository(dioClient: Get.find<DioClient>()),
      );
    }

    if (!Get.isRegistered<PosController>()) {
      Get.lazyPut<PosController>(
        () => PosController(
          invoiceRepository: Get.find<InvoiceRepository>(),
          productLocalSource: Get.find<ProductLocalSource>(),
          tokenStorage: Get.find<TokenStorageService>(),
          network: Get.find<NetworkService>(),
          customerRepository: Get.find<CustomerRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<StoreSettingsRepository>()) {
      Get.lazyPut<StoreSettingsRepository>(
        () => StoreSettingsRepository(
          dioClient: Get.find<DioClient>(),
          tokenStorage: Get.find<TokenStorageService>(),
        ),
      );
    }

    if (!Get.isRegistered<SettingsController>()) {
      Get.lazyPut<SettingsController>(
        () => SettingsController(
          repository: Get.find<StoreSettingsRepository>(),
          tokenStorage: Get.find<TokenStorageService>(),
          appSettings: Get.find<AppSettingsService>(),
        ),
      );
    }

    if (!Get.isRegistered<AuthRepository>()) {
      Get.lazyPut<AuthRepository>(
        () => AuthRepository(
          dioClient: Get.find<DioClient>(),
          tokenStorage: Get.find<TokenStorageService>(),
        ),
      );
    }

    if (!Get.isRegistered<MainShellController>()) {
      Get.lazyPut<MainShellController>(
        () => MainShellController(
          tokenStorage: Get.find<TokenStorageService>(),
          settings: Get.find<AppSettingsService>(),
          productRepository: Get.find<ProductRepository>(),
          authRepository: Get.find<AuthRepository>(),
          network: Get.find<NetworkService>(),
        ),
      );
    }
  }
}
