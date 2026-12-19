import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../data/datasources/category_local_source.dart';
import '../../data/repositories/category_repository.dart';
import '../controllers/category_controller.dart';

class CategoryBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<CategoryRepository>()) {
      Get.lazyPut<CategoryRepository>(
        () => CategoryRepository(
          dioClient: Get.find<DioClient>(),
          localSource: Get.find<CategoryLocalSource>(),
        ),
      );
    }

    if (!Get.isRegistered<CategoryController>()) {
      Get.lazyPut<CategoryController>(
        () => CategoryController(
          repository: Get.find<CategoryRepository>(),
          tokenStorage: Get.find<TokenStorageService>(),
          network: Get.find<NetworkService>(),
        ),
      );
    }
  }
}
