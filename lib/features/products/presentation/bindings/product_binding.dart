import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../data/datasources/product_local_source.dart';
import '../../data/repositories/product_repository.dart';
import '../controllers/product_controller.dart';

class ProductBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ProductRepository>()) {
      Get.lazyPut<ProductRepository>(
        () => ProductRepository(
          dioClient: Get.find<DioClient>(),
          localSource: Get.find<ProductLocalSource>(),
        ),
      );
    }

    if (!Get.isRegistered<ProductController>()) {
      Get.lazyPut<ProductController>(
        () => ProductController(
          productRepository: Get.find<ProductRepository>(),
          tokenStorage: Get.find<TokenStorageService>(),
          network: Get.find<NetworkService>(),
        ),
      );
    }
  }
}
