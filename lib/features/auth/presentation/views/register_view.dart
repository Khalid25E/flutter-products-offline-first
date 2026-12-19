import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('register_appbar'.tr),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.storefront_rounded,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'register_title'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'register_subtitle'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: controller.registerFormKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: controller.registerFullNameController,
                              textInputAction: TextInputAction.next,
                              validator: controller.validateFullName,
                              decoration: InputDecoration(
                                labelText: 'full_name_label'.tr,
                                hintText: 'full_name_hint'.tr,
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller:
                                  controller.registerStoreNameController,
                              textInputAction: TextInputAction.next,
                              validator: controller.validateStoreName,
                              decoration: InputDecoration(
                                labelText: 'store_name_label'.tr,
                                hintText: 'store_name_hint'.tr,
                                prefixIcon: const Icon(
                                  Icons.store_mall_directory_outlined,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'currency_label'.tr,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Obx(
                              () => Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: AuthController.availableCurrencies
                                    .map((currency) {
                                      final isSelected =
                                          controller.selectedCurrency.value ==
                                          currency;
                                      return ChoiceChip(
                                        label: Text(
                                          currency,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        selected: isSelected,
                                        onSelected: (_) =>
                                            controller.selectCurrency(currency),
                                      );
                                    })
                                    .toList(),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: controller.registerEmailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: controller.validateEmail,
                              decoration: InputDecoration(
                                labelText: 'email_label'.tr,
                                hintText: 'email_hint'.tr,
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Obx(
                              () => TextFormField(
                                controller:
                                    controller.registerPasswordController,
                                obscureText:
                                    controller.isRegisterPasswordHidden.value,
                                textInputAction: TextInputAction.next,
                                validator: controller.validatePassword,
                                decoration: InputDecoration(
                                  labelText: 'password_label'.tr,
                                  hintText: 'password_hint'.tr,
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    onPressed: controller
                                        .toggleRegisterPasswordVisibility,
                                    tooltip:
                                        controller
                                            .isRegisterPasswordHidden
                                            .value
                                        ? 'show_password'.tr
                                        : 'hide_password'.tr,
                                    icon: Icon(
                                      controller.isRegisterPasswordHidden.value
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Obx(
                              () => TextFormField(
                                controller: controller
                                    .registerConfirmPasswordController,
                                obscureText:
                                    controller.isConfirmPasswordHidden.value,
                                textInputAction: TextInputAction.done,
                                validator: controller.validateConfirmPassword,
                                onFieldSubmitted: (_) => controller.register(),
                                decoration: InputDecoration(
                                  labelText: 'confirm_password_label'.tr,
                                  hintText: 'confirm_password_hint'.tr,
                                  prefixIcon: const Icon(
                                    Icons.lock_reset_outlined,
                                  ),
                                  suffixIcon: IconButton(
                                    onPressed: controller
                                        .toggleConfirmPasswordVisibility,
                                    tooltip:
                                        controller.isConfirmPasswordHidden.value
                                        ? 'show_password'.tr
                                        : 'hide_password'.tr,
                                    icon: Icon(
                                      controller.isConfirmPasswordHidden.value
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Obx(
                              () => FilledButton(
                                onPressed: controller.isLoading.value
                                    ? null
                                    : controller.register,
                                child: controller.isLoading.value
                                    ? SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: colorScheme.onPrimary,
                                        ),
                                      )
                                    : Text('create_account_button'.tr),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'have_account_question'.tr,
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      TextButton(
                        onPressed: () {
                          if (Get.previousRoute == AppRoutes.login) {
                            Get.back();
                          } else {
                            Get.offAllNamed(AppRoutes.login);
                          }
                        },
                        child: Text(
                          'login_button'.tr,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
