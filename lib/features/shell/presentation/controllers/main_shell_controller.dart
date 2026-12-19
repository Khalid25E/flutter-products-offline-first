import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../categories/data/repositories/category_repository.dart';
import '../../../dashboard/data/repositories/dashboard_repository.dart';
import '../../../products/data/repositories/product_repository.dart';

class MainShellController extends GetxController {
  MainShellController({
    required this._tokenStorage,
    required this._settings,
    required this._productRepository,
  });

  final TokenStorageService _tokenStorage;
  final AppSettingsService _settings;
  final ProductRepository _productRepository;

  final currentIndex = 0.obs;

  bool get isOwner => _tokenStorage.isOwner;

  bool get isCashier => _tokenStorage.isCashier;

  String get userRole => _tokenStorage.userRole;

  String get displayRole => isOwner ? 'role_owner'.tr : 'role_cashier'.tr;

  String get userFullName {
    final name = _tokenStorage.userFullName;
    if (name != null && name.isNotEmpty) return name;
    return _tokenStorage.userEmail ?? '';
  }

  String get userEmail => _tokenStorage.userEmail ?? '';

  String get storeName {
    final store = _tokenStorage.storeName;
    if (store != null && store.isNotEmpty) return store;
    return 'app_name'.tr;
  }

  String get currency => _tokenStorage.currency;

  AppSettingsService get settings => _settings;

  void changeTab(int index) {
    final maxIndex = isOwner ? 3 : 2;
    if (index < 0 || index > maxIndex) return;
    currentIndex.value = index;
  }

  Future<void> logout() async {
    await _productRepository.clearLocalData();
    if (Get.isRegistered<CategoryRepository>()) {
      await Get.find<CategoryRepository>().clearLocalData();
    }
    if (Get.isRegistered<DashboardRepository>()) {
      await Get.find<DashboardRepository>().clearCache();
    }
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().clearAll();
    }
    await _tokenStorage.clearSession();
    Get.offAllNamed(AppRoutes.login);
  }
}
