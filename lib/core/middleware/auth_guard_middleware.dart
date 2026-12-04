import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../storage/token_storage_service.dart';

class AuthGuardMiddleware extends GetMiddleware {
  AuthGuardMiddleware({super.priority});

  @override
  RouteSettings? redirect(String? route) {
    final tokenStorage = Get.find<TokenStorageService>();
    if (!tokenStorage.hasValidSession) {
      return const RouteSettings(name: AppRoutes.login);
    }
    return null;
  }
}

class GuestMiddleware extends GetMiddleware {
  GuestMiddleware({super.priority});

  @override
  RouteSettings? redirect(String? route) {
    final tokenStorage = Get.find<TokenStorageService>();
    if (tokenStorage.hasValidSession) {
      return const RouteSettings(name: AppRoutes.products);
    }
    return null;
  }
}
