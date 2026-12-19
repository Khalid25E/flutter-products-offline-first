import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../products/data/models/sync_status.dart';
import '../../data/models/invoice_model.dart';
import '../controllers/invoice_controller.dart';

class InvoicesView extends GetView<InvoiceController> {
  const InvoicesView({super.key});

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDate(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}/${dt.month}/${dt.day} • $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('invoices_and_debts_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'sync_button'.tr,
              onPressed: controller.isSyncing.value
                  ? null
                  : () => controller.sync(showFeedback: true),
              icon: controller.isSyncing.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.invoices.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = controller.filteredInvoices;

        return Column(
          children: [
            // Payment / Debt Filter Chips
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                children: [
                  _FilterChipItem(
                    label: 'all_categories'.tr,
                    selected:
                        controller.selectedFilter.value == InvoiceFilter.all,
                    onTap: () =>
                        controller.selectedFilter.value = InvoiceFilter.all,
                  ),
                  _FilterChipItem(
                    label:
                        '${'unpaid_debts_tab'.tr} (${controller.unpaidDebtsCount})',
                    selected:
                        controller.selectedFilter.value ==
                        InvoiceFilter.unpaidDebts,
                    onTap: () => controller.selectedFilter.value =
                        InvoiceFilter.unpaidDebts,
                  ),
                  _FilterChipItem(
                    label: 'payment_cash'.tr,
                    selected:
                        controller.selectedFilter.value == InvoiceFilter.cash,
                    onTap: () =>
                        controller.selectedFilter.value = InvoiceFilter.cash,
                  ),
                  _FilterChipItem(
                    label: 'payment_credit'.tr,
                    selected:
                        controller.selectedFilter.value == InvoiceFilter.credit,
                    onTap: () =>
                        controller.selectedFilter.value = InvoiceFilter.credit,
                  ),
                ],
              ),
            ),

            // Date Filter Row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Row(
                children: [
                  _DateChip(
                    label: 'date_all'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.all,
                    onTap: () => controller.selectedDateFilter.value =
                        InvoiceDateFilter.all,
                  ),
                  const SizedBox(width: 8),
                  _DateChip(
                    label: 'date_today'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.today,
                    onTap: () => controller.selectedDateFilter.value =
                        InvoiceDateFilter.today,
                  ),
                  const SizedBox(width: 8),
                  _DateChip(
                    label: 'date_last7'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.last7Days,
                    onTap: () => controller.selectedDateFilter.value =
                        InvoiceDateFilter.last7Days,
                  ),
                ],
              ),
            ),

            Expanded(
              child: items.isEmpty
                  ? RefreshIndicator(
                      onRefresh: () => controller.sync(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 100),
                          Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 54,
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'no_invoices_found'.tr,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => controller.sync(),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final invoice = items[index];
                          return _InvoiceCard(
                            invoice: invoice,
                            currency: controller.currency,
                            formattedTotal: _fmt(invoice.total),
                            formattedProfit: invoice.totalProfit != null
                                ? _fmt(invoice.totalProfit!)
                                : null,
                            formattedDate: _fmtDate(invoice.createdAt),
                            showProfit: controller.canViewCostAndProfit,
                            canMarkPaid:
                                !invoice.isPaid && controller.canSellOnCredit,
                            onTap: () => _openInvoiceDetails(context, invoice),
                            onMarkPaid: () => _confirmMarkPaid(context, invoice),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _confirmMarkPaid(
    BuildContext context,
    InvoiceModel invoice,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('mark_paid_title'.tr),
        content: Text(
          'mark_paid_confirm'.trParams({
            'number': invoice.displayNumber,
            'amount': '${_fmt(invoice.total)} ${controller.currency}',
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              minimumSize: const Size(100, 42),
            ),
            child: Text('mark_paid_button'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.markAsPaid(invoice);
    }
  }

  Future<void> _openInvoiceDetails(
    BuildContext context,
    InvoiceModel invoice,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${'invoice_label'.tr} ${invoice.displayNumber}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  _StatusTag(
                    label: invoice.isPaid
                        ? 'status_paid'.tr
                        : 'status_unpaid_debt'.tr,
                    color: invoice.isPaid
                        ? AppTheme.successColor
                        : AppTheme.errorColor,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _fmtDate(invoice.createdAt),
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              if (invoice.customerName != null &&
                  invoice.customerName!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '${'customer_name_label'.tr}: ${invoice.customerName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
              const Divider(height: 24),
              ...invoice.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.productName} × ${item.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${_fmt(item.lineTotal)} ${controller.currency}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
              _DetailRow(
                label: 'subtotal_label'.tr,
                value: '${_fmt(invoice.subtotal)} ${controller.currency}',
              ),
              if (invoice.discount > 0)
                _DetailRow(
                  label: 'discount_label'.tr,
                  value: '- ${_fmt(invoice.discount)} ${controller.currency}',
                ),
              _DetailRow(
                label: 'final_total_label'.tr,
                value: '${_fmt(invoice.total)} ${controller.currency}',
                isBold: true,
              ),
              if (controller.canViewCostAndProfit &&
                  invoice.totalProfit != null)
                _DetailRow(
                  label: 'invoice_profit_label'.tr,
                  value: '${_fmt(invoice.totalProfit!)} ${controller.currency}',
                  valueColor: AppTheme.successColor,
                ),
              const SizedBox(height: 20),
              if (!invoice.isPaid && controller.canSellOnCredit) ...[
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await _confirmMarkPaid(context, invoice);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text('mark_paid_button'.tr),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () => controller.shareInvoicePdf(invoice),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text('share_invoice_pdf'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.invoice,
    required this.currency,
    required this.formattedTotal,
    required this.formattedDate,
    required this.showProfit,
    required this.canMarkPaid,
    required this.onTap,
    required this.onMarkPaid,
    this.formattedProfit,
  });

  final InvoiceModel invoice;
  final String currency;
  final String formattedTotal;
  final String? formattedProfit;
  final String formattedDate;
  final bool showProfit;
  final bool canMarkPaid;
  final VoidCallback onTap;
  final VoidCallback onMarkPaid;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isPending = invoice.syncStatus != SyncStatus.synced;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${'invoice_label'.tr} ${invoice.displayNumber}',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    '$formattedTotal $currency',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    formattedDate,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (invoice.customerName != null &&
                      invoice.customerName!.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        invoice.customerName!,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _StatusTag(
                    label: invoice.isCredit
                        ? 'payment_credit'.tr
                        : 'payment_cash'.tr,
                    color: invoice.isCredit
                        ? AppTheme.warningColor
                        : colorScheme.primary,
                  ),
                  _StatusTag(
                    label: invoice.isPaid
                        ? 'status_paid'.tr
                        : 'status_unpaid_debt'.tr,
                    color: invoice.isPaid
                        ? AppTheme.successColor
                        : AppTheme.errorColor,
                  ),
                  _StatusTag(
                    label: isPending
                        ? 'badge_pending_create'.tr
                        : 'badge_synced'.tr,
                    color: isPending
                        ? AppTheme.warningColor
                        : AppTheme.successColor,
                  ),
                  if (showProfit && formattedProfit != null)
                    _StatusTag(
                      label:
                          '${'invoice_profit_label'.tr}: $formattedProfit $currency',
                      color: AppTheme.successColor,
                    ),
                ],
              ),
              if (canMarkPaid) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.tonalIcon(
                    onPressed: onMarkPaid,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text('mark_paid_button'.tr),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              fontSize: isBold ? 15.5 : 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              fontSize: isBold ? 16 : 14,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
