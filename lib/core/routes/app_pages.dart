import 'package:get/get.dart';

import '../../features/auth/presentation/bindings/auth_binding.dart';
import '../../features/auth/presentation/views/forgot_password_view.dart';
import '../../features/auth/presentation/views/login_view.dart';
import '../../features/auth/presentation/views/register_view.dart';
import '../../features/auth/presentation/views/reset_password_view.dart';
import '../../features/auth/presentation/views/verify_otp_view.dart';
import '../../features/categories/presentation/bindings/category_binding.dart';
import '../../features/categories/presentation/views/categories_view.dart';
import '../../features/customers/data/repositories/customer_repository.dart';
import '../../features/customers/presentation/controllers/customer_controller.dart';
import '../../features/customers/presentation/views/customers_view.dart';
import '../../features/expenses/data/repositories/expense_repository.dart';
import '../../features/expenses/presentation/controllers/expense_controller.dart';
import '../../features/expenses/presentation/views/expenses_view.dart';
import '../../features/invoices/data/datasources/invoice_local_source.dart';
import '../../features/invoices/data/repositories/invoice_repository.dart';
import '../../features/invoices/presentation/controllers/invoice_controller.dart';
import '../../features/invoices/presentation/views/invoices_view.dart';
import '../../features/notifications/presentation/views/notification_center_view.dart';
import '../../features/onboarding/views/onboarding_view.dart';
import '../../features/onboarding/views/splash_view.dart';
import '../../features/printer/data/services/thermal_printer_service.dart';
import '../../features/printer/presentation/controllers/thermal_printer_controller.dart';
import '../../features/printer/presentation/views/thermal_printer_view.dart';
import '../../features/products/data/datasources/product_local_source.dart';
import '../../features/products/presentation/bindings/product_binding.dart';
import '../../features/products/presentation/views/products_view.dart';
import '../../features/purchases/data/repositories/purchase_repository.dart';
import '../../features/purchases/presentation/controllers/purchase_controller.dart';
import '../../features/purchases/presentation/views/purchases_view.dart';
import '../../features/reports/presentation/controllers/report_controller.dart';
import '../../features/reports/presentation/views/reports_view.dart';
import '../../features/settings/views/legal_view.dart';
import '../../features/shifts/data/repositories/shift_repository.dart';
import '../../features/shifts/presentation/controllers/shift_controller.dart';
import '../../features/shifts/presentation/views/shifts_view.dart';
import '../../features/shell/presentation/bindings/main_shell_binding.dart';
import '../../features/shell/presentation/views/main_shell_view.dart';
import '../../features/staff/data/repositories/staff_repository.dart';
import '../../features/staff/presentation/controllers/staff_controller.dart';
import '../../features/staff/presentation/views/staff_view.dart';
import '../middleware/auth_guard_middleware.dart';
import '../network/dio_client.dart';
import '../network/network_service.dart';
import '../storage/token_storage_service.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static const String initial = AppRoutes.splash;

  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
    ),
    GetPage(
      name: AppRoutes.legal,
      page: () => const LegalView(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.verifyOtp,
      page: () => const VerifyOtpView(),
      binding: AuthBinding(),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
      binding: AuthBinding(),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.resetPassword,
      page: () => const ResetPasswordView(),
      binding: AuthBinding(),
      middlewares: [GuestMiddleware()],
    ),
    GetPage(
      name: AppRoutes.main,
      page: () => const MainShellView(),
      binding: MainShellBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.products,
      page: () => const ProductsView(),
      binding: ProductBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.categories,
      page: () => const CategoriesView(),
      binding: CategoryBinding(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationCenterView(),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.invoices,
      page: () => const InvoicesView(),
      binding: BindingsBuilder(() {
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
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.purchases,
      page: () => const PurchasesView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<PurchaseRepository>()) {
          Get.lazyPut<PurchaseRepository>(
            () => PurchaseRepository(dioClient: Get.find<DioClient>()),
          );
        }
        Get.lazyPut<PurchaseController>(
          () => PurchaseController(
            repository: Get.find<PurchaseRepository>(),
            tokenStorage: Get.find<TokenStorageService>(),
            network: Get.find<NetworkService>(),
            productLocalSource: Get.find<ProductLocalSource>(),
          ),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.expenses,
      page: () => const ExpensesView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<ExpenseRepository>()) {
          Get.lazyPut<ExpenseRepository>(
            () => ExpenseRepository(dioClient: Get.find<DioClient>()),
          );
        }
        Get.lazyPut<ExpenseController>(
          () => ExpenseController(
            repository: Get.find<ExpenseRepository>(),
            tokenStorage: Get.find<TokenStorageService>(),
            network: Get.find<NetworkService>(),
          ),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.staff,
      page: () => const StaffView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<StaffRepository>(
          () => StaffRepository(dioClient: Get.find<DioClient>()),
        );
        Get.lazyPut<StaffController>(
          () => StaffController(repository: Get.find<StaffRepository>()),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.reports,
      page: () => const ReportsView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<InvoiceRepository>()) {
          Get.lazyPut<InvoiceRepository>(
            () => InvoiceRepository(
              dioClient: Get.find<DioClient>(),
              localSource: Get.find<InvoiceLocalSource>(),
            ),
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
        Get.lazyPut<ReportController>(
          () => ReportController(
            invoiceRepository: Get.find<InvoiceRepository>(),
            purchaseRepository: Get.find<PurchaseRepository>(),
            expenseRepository: Get.find<ExpenseRepository>(),
            tokenStorage: Get.find<TokenStorageService>(),
            network: Get.find<NetworkService>(),
          ),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.customers,
      page: () => const CustomersView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<CustomerRepository>()) {
          Get.lazyPut<CustomerRepository>(
            () => CustomerRepository(dioClient: Get.find<DioClient>()),
          );
        }
        Get.lazyPut<CustomerController>(
          () => CustomerController(
            repository: Get.find<CustomerRepository>(),
            tokenStorage: Get.find<TokenStorageService>(),
            network: Get.find<NetworkService>(),
          ),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.shifts,
      page: () => const ShiftsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<ShiftRepository>(
          () => ShiftRepository(dioClient: Get.find<DioClient>()),
        );
        Get.lazyPut<ShiftController>(
          () => ShiftController(
            repository: Get.find<ShiftRepository>(),
            tokenStorage: Get.find<TokenStorageService>(),
            network: Get.find<NetworkService>(),
          ),
        );
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
    GetPage(
      name: AppRoutes.printer,
      page: () => const ThermalPrinterView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<ThermalPrinterService>()) {
          Get.put<ThermalPrinterService>(
            ThermalPrinterService(),
            permanent: true,
          );
        }
        if (!Get.isRegistered<ThermalPrinterController>()) {
          Get.lazyPut<ThermalPrinterController>(
            () => ThermalPrinterController(
              service: Get.find<ThermalPrinterService>(),
              tokenStorage: Get.find<TokenStorageService>(),
            ),
          );
        }
      }),
      middlewares: [AuthGuardMiddleware()],
    ),
  ];
}
