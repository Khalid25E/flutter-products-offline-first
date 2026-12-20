import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/services/thermal_printer_service.dart';
import '../controllers/thermal_printer_controller.dart';

class ThermalPrinterView extends GetView<ThermalPrinterController> {
  const ThermalPrinterView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('thermal_printer_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'printer_refresh_devices'.tr,
              onPressed: controller.isScanning.value
                  ? null
                  : controller.scanPairedPrinters,
              icon: controller.isScanning.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.bluetooth_searching_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Obx(
          () => ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              MediaQuery.paddingOf(context).bottom + 24,
            ),
            children: [
              // Paper Width Selection Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.straighten_rounded,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'printer_paper_width_title'.tr,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: Center(
                                child: Text('printer_paper_58mm'.tr),
                              ),
                              selected:
                                  controller.paperWidth.value ==
                                  ThermalPaperWidth.mm58,
                              onSelected: (_) => controller.setPaperWidth(
                                ThermalPaperWidth.mm58,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceChip(
                              label: Center(
                                child: Text('printer_paper_80mm'.tr),
                              ),
                              selected:
                                  controller.paperWidth.value ==
                                  ThermalPaperWidth.mm80,
                              onSelected: (_) => controller.setPaperWidth(
                                ThermalPaperWidth.mm80,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Saved Default Printer Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.print_rounded,
                            color: controller.hasSavedPrinter
                                ? AppTheme.successColor
                                : colorScheme.onSurfaceVariant,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'printer_default_section'.tr,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (controller.hasSavedPrinter)
                            TextButton(
                              onPressed: controller.clearDefaultPrinter,
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.error,
                              ),
                              child: Text('printer_remove_default'.tr),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (controller.hasSavedPrinter) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppTheme.successColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      controller.savedPrinterName.value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      controller.savedPrinterMac.value,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: controller.isPrinting.value
                              ? null
                              : controller.printTestReceipt,
                          icon: controller.isPrinting.value
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.receipt_long_rounded),
                          label: Text('printer_test_receipt_button'.tr),
                        ),
                      ] else
                        Text(
                          'printer_none_selected'.tr,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 13.5,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Paired Bluetooth Printers Section
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'printer_paired_section'.tr,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: controller.isScanning.value
                        ? null
                        : controller.scanPairedPrinters,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text('printer_refresh_devices'.tr),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (controller.statusNotice.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.warningColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppTheme.warningColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            controller.statusNotice.value,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (controller.pairedDevices.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(
                          Icons.bluetooth_rounded,
                          size: 44,
                          color: colorScheme.primary.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'printer_scan_hint'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...controller.pairedDevices.map((device) {
                  final isSelected =
                      controller.savedPrinterMac.value == device.macAddress;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              (isSelected
                                      ? AppTheme.successColor
                                      : colorScheme.primary)
                                  .withValues(alpha: 0.14),
                          child: Icon(
                            isSelected
                                ? Icons.check_rounded
                                : Icons.print_outlined,
                            color: isSelected
                                ? AppTheme.successColor
                                : colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          device.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          device.macAddress,
                          textDirection: TextDirection.ltr,
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () =>
                              controller.selectDefaultPrinter(device),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: Text(
                            isSelected
                                ? 'printer_selected_badge'.tr
                                : 'printer_choose_button'.tr,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
