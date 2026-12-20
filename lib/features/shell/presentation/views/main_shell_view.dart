import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../dashboard/presentation/views/dashboard_view.dart';
import '../../../pos/presentation/views/pos_view.dart';
import '../../../products/presentation/views/products_view.dart';
import '../../../settings/presentation/views/settings_view.dart';
import '../controllers/main_shell_controller.dart';

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  Future<void> _confirmExitApp(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.exit_to_app_rounded, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text('exit_app_title'.tr)),
          ],
        ),
        content: Text('exit_app_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
            ),
            child: Text('exit_app_button'.tr),
          ),
        ],
      ),
    );

    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _confirmExitApp(context);
      },
      child: Obx(() {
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
      }),
    );
  }
}
