import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../controllers/auth_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthRepository>()) {
      Get.put<AuthRepository>(
        AuthRepository(
          dioClient: Get.find<DioClient>(),
          tokenStorage: Get.find<TokenStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(
        AuthController(authRepository: Get.find<AuthRepository>()),
        permanent: true,
      );
    }
  }
}
