import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/invoice_pdf_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../../printer/data/services/thermal_printer_service.dart';
import '../../../products/data/models/sync_status.dart';

class ReceiptView extends StatefulWidget {
  const ReceiptView({
    super.key,
    required this.invoice,
    required this.storeName,
    required this.currency,
  });

  final InvoiceModel invoice;
  final String storeName;
  final String currency;

  @override
  State<ReceiptView> createState() => _ReceiptViewState();
}

class _ReceiptViewState extends State<ReceiptView> {
  bool _isSharing = false;
  bool _isPrintingThermal = false;

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDate(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}/${dt.month}/${dt.day} • $h:$m';
  }

  Future<void> _sharePdf() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      await InvoicePdfService.shareReceipt(
        invoice: widget.invoice,
        storeName: widget.storeName,
        currency: widget.currency,
      );
    } catch (_) {
      Get.snackbar(
        'warning_title'.tr,
        'pdf_share_failed'.tr,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.errorColor,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _printThermal() async {
    if (_isPrintingThermal) return;
    setState(() => _isPrintingThermal = true);
    try {
      final service = Get.isRegistered<ThermalPrinterService>()
          ? Get.find<ThermalPrinterService>()
          : Get.put<ThermalPrinterService>(
              ThermalPrinterService(),
              permanent: true,
            );
      final status = await service.printInvoice(
        invoice: widget.invoice,
        storeName: widget.storeName,
        currency: widget.currency,
      );
      if (status == ThermalPrintStatus.success) {
        Get.snackbar(
          'success_title'.tr,
          'printer_print_success'.tr,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.successColor,
          colorText: Colors.white,
        );
      } else if (status == ThermalPrintStatus.noPrinterConfigured) {
        Get.snackbar(
          'warning_title'.tr,
          'printer_select_first_notice'.tr,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.warningColor,
          colorText: Colors.white,
        );
        Get.toNamed(AppRoutes.printer);
      } else {
        final msgKey = switch (status) {
          ThermalPrintStatus.permissionDenied => 'printer_permission_denied',
          ThermalPrintStatus.bluetoothDisabled => 'printer_bluetooth_off',
          ThermalPrintStatus.connectionFailed => 'printer_connection_failed',
          _ => 'printer_print_failed',
        };
        Get.snackbar(
          'warning_title'.tr,
          msgKey.tr,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          backgroundColor: AppTheme.errorColor,
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) setState(() => _isPrintingThermal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final invoice = widget.invoice;
    final isPending = invoice.syncStatus != SyncStatus.synced;

    return Scaffold(
      appBar: AppBar(title: Text('receipt_title'.tr)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 40,
                        color: AppTheme.successColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'invoice_issued_success'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (isPending) ...[
                    const SizedBox(height: 6),
                    Text(
                      'invoice_saved_offline_notice'.tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.warningColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.storeName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${'invoice_label'.tr} ${invoice.displayNumber}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Divider(height: 24),
                          _ReceiptRow(
                            label: 'date_label'.tr,
                            value: _fmtDate(invoice.createdAt),
                          ),
                          _ReceiptRow(
                            label: 'payment_method_label'.tr,
                            value: invoice.isCredit
                                ? 'payment_credit'.tr
                                : 'payment_cash'.tr,
                          ),
                          if (invoice.customerName != null &&
                              invoice.customerName!.isNotEmpty)
                            _ReceiptRow(
                              label: 'customer_name_label'.tr,
                              value: invoice.customerName!,
                            ),
                          const Divider(height: 24),
                          ...invoice.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.productName} × ${item.quantity}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_fmt(item.lineTotal)} ${widget.currency}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 24),
                          _ReceiptRow(
                            label: 'subtotal_label'.tr,
                            value: '${_fmt(invoice.subtotal)} ${widget.currency}',
                          ),
                          if (invoice.discount > 0)
                            _ReceiptRow(
                              label: 'discount_label'.tr,
                              value:
                                  '- ${_fmt(invoice.discount)} ${widget.currency}',
                            ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'final_total_label'.tr,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${_fmt(invoice.total)} ${widget.currency}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isPrintingThermal ? null : _printThermal,
                    icon: _isPrintingThermal
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.print_rounded),
                    label: Text('thermal_print_button'.tr),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: _isSharing ? null : _sharePdf,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: _isSharing
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.primary,
                            ),
                          )
                        : const Icon(Icons.share_rounded),
                    label: Text('share_receipt_button'.tr),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: Text('new_sale_button'.tr),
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

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
