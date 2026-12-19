import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../dashboard/presentation/views/dashboard_view.dart';
import '../../../pos/presentation/views/pos_view.dart';
import '../../../products/presentation/views/products_view.dart';
import '../../../settings/presentation/views/settings_view.dart';
import '../controllers/main_shell_controller.dart';

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  @override
  Widget build(BuildContext context) {
    final isOwner = controller.isOwner;

    final pages = isOwner
        ? const <Widget>[
            DashboardView(),
            PosView(),
            ProductsView(embedded: true),
            SettingsView(isCashierTab: false),
          ]
        : const <Widget>[
            PosView(),
            ProductsView(embedded: true),
            SettingsView(isCashierTab: true),
          ];

    final destinations = isOwner
        ? <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded),
              label: 'tab_home'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.point_of_sale_outlined),
              selectedIcon: const Icon(Icons.point_of_sale_rounded),
              label: 'tab_pos'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2_rounded),
              label: 'tab_inventory'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: 'tab_more'.tr,
            ),
          ]
        : <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.point_of_sale_outlined),
              selectedIcon: const Icon(Icons.point_of_sale_rounded),
              label: 'tab_pos'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2_rounded),
              label: 'tab_products'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: 'tab_invoices_settings'.tr,
            ),
          ];

    return Obx(() {
      final index = controller.currentIndex.value.clamp(0, pages.length - 1);
      return Scaffold(
        body: IndexedStack(
          index: index,
          children: pages,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: controller.changeTab,
          destinations: destinations,
        ),
      );
    });
  }
}
