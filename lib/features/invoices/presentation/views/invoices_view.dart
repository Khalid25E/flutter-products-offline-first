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
            // Payment / Debt Filter Chips — 4 balanced tabs fitting cleanly in a single row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: _FilterChipItem(
                      label: 'all_categories'.tr,
                      selected:
                          controller.selectedFilter.value == InvoiceFilter.all,
                      onTap: () =>
                          controller.selectedFilter.value = InvoiceFilter.all,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: _FilterChipItem(
                      label:
                          '${'invoices_debts_short_tab'.tr} (${controller.unpaidDebtsCount})',
                      selected:
                          controller.selectedFilter.value ==
                          InvoiceFilter.unpaidDebts,
                      onTap: () => controller.selectedFilter.value =
                          InvoiceFilter.unpaidDebts,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _FilterChipItem(
                      label: 'payment_cash'.tr,
                      selected:
                          controller.selectedFilter.value == InvoiceFilter.cash,
                      onTap: () =>
                          controller.selectedFilter.value = InvoiceFilter.cash,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _FilterChipItem(
                      label: 'invoices_credit_short_tab'.tr,
                      selected:
                          controller.selectedFilter.value ==
                          InvoiceFilter.credit,
                      onTap: () => controller.selectedFilter.value =
                          InvoiceFilter.credit,
                    ),
                  ),
                ],
              ),
            ),

            // Date Filter Row (with Custom Range DateRangePicker)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                children: [
                  _DateChip(
                    label: 'date_all'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.all,
                    onTap: () =>
                        controller.selectDateFilter(InvoiceDateFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _DateChip(
                    label: 'date_today'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.today,
                    onTap: () =>
                        controller.selectDateFilter(InvoiceDateFilter.today),
                  ),
                  const SizedBox(width: 8),
                  _DateChip(
                    label: 'date_last7'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.last7Days,
                    onTap: () => controller.selectDateFilter(
                      InvoiceDateFilter.last7Days,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _DateChip(
                    icon: Icons.date_range_rounded,
                    label: controller.customDateRange.value != null
                        ? _fmtRange(controller.customDateRange.value!)
                        : 'custom_date_range'.tr,
                    selected:
                        controller.selectedDateFilter.value ==
                        InvoiceDateFilter.custom,
                    onTap: () => _pickCustomRange(context),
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
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
                                  child: Text(
                                    'no_invoices_subtitle'.tr,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.5,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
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

  String _fmtRange(DateTimeRange range) {
    return '${range.start.day}/${range.start.month} - ${range.end.day}/${range.end.month}';
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: controller.customDateRange.value,
      helpText: 'select_date_range_help'.tr,
    );
    if (picked != null) {
      await controller.applyCustomDateRange(picked);
    }
  }

  Future<void> _confirmMarkPaid(
    BuildContext context,
    InvoiceModel invoice,
  ) async {
    final settleAmount = invoice.remainingAmount > 0
        ? invoice.remainingAmount
        : invoice.total;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('mark_paid_title'.tr),
        content: Text(
          'mark_paid_confirm'.trParams({
            'number': invoice.displayNumber,
            'amount': '${_fmt(settleAmount)} ${controller.currency}',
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
      builder: (sheetContext) {
        final bottomPadding =
            MediaQuery.viewInsetsOf(sheetContext).bottom +
            MediaQuery.paddingOf(sheetContext).bottom +
            16;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.productName} × ${item.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (item.returnedQuantity > 0)
                              Text(
                                'returned_qty_hint'.trParams({
                                  'count': '${item.returnedQuantity}',
                                }),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.warningColor,
                                ),
                              ),
                          ],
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
              if (invoice.returnedAmount > 0)
                _DetailRow(
                  label: 'returned_amount_label'.tr,
                  value:
                      '- ${_fmt(invoice.returnedAmount)} ${controller.currency}',
                  valueColor: AppTheme.errorColor,
                ),
              if (invoice.isCredit && !invoice.isPaid) ...[
                _DetailRow(
                  label: 'customer_total_paid_label'.tr,
                  value: '${_fmt(invoice.paidAmount)} ${controller.currency}',
                  valueColor: AppTheme.successColor,
                ),
                _DetailRow(
                  label: 'customer_remaining_label'.tr,
                  value:
                      '${_fmt(invoice.remainingAmount)} ${controller.currency}',
                  valueColor: AppTheme.errorColor,
                ),
              ],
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
              if (controller.isOwner && invoice.canReturnItems) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    if (context.mounted) {
                      await _openReturnItemsSheet(context, invoice);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.warningColor,
                    side: const BorderSide(color: AppTheme.warningColor),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: const Icon(Icons.assignment_return_outlined),
                  label: Text('return_items_button'.tr),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton.tonalIcon(
                onPressed: () => controller.printInvoiceThermally(invoice),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.print_rounded),
                label: Text('thermal_print_button'.tr),
              ),
              const SizedBox(height: 10),
              Obx(
                () => OutlinedButton.icon(
                  onPressed: controller.isSharingPdf.value
                      ? null
                      : () => controller.shareInvoicePdf(invoice),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  icon: controller.isSharingPdf.value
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
              ),
            ],
          ),
        ),
      );
      },
    );
  }

  Future<void> _openReturnItemsSheet(
    BuildContext context,
    InvoiceModel invoice,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReturnItemsBottomSheet(
        invoice: invoice,
        currency: controller.currency,
        isSubmittingObs: controller.isUpdating,
        onSubmit: ({required itemQuantities, reason}) => controller.returnItems(
          invoice: invoice,
          itemQuantities: itemQuantities,
          reason: reason,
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
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: selected
          ? colorScheme.primary.withValues(alpha: 0.14)
          : colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      avatar: icon != null ? Icon(icon, size: 15) : null,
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

  String _fmtNum(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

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
                  if (invoice.isPartiallyReturned)
                    _StatusTag(
                      label: 'return_status_partial'.tr,
                      color: AppTheme.warningColor,
                    ),
                  if (invoice.isFullyReturned)
                    _StatusTag(
                      label: 'return_status_full'.tr,
                      color: AppTheme.errorColor,
                    ),
                  if (invoice.hasPartialPayment)
                    _StatusTag(
                      label:
                          '${'invoice_paid_remaining_label'.trParams({'paid': _fmtNum(invoice.paidAmount), 'remaining': _fmtNum(invoice.remainingAmount)})} $currency',
                      color: AppTheme.warningColor,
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

class _ReturnItemsBottomSheet extends StatefulWidget {
  const _ReturnItemsBottomSheet({
    required this.invoice,
    required this.currency,
    required this.isSubmittingObs,
    required this.onSubmit,
  });

  final InvoiceModel invoice;
  final String currency;
  final RxBool isSubmittingObs;
  final Future<bool> Function({
    required Map<int, int> itemQuantities,
    String? reason,
  })
  onSubmit;

  @override
  State<_ReturnItemsBottomSheet> createState() =>
      _ReturnItemsBottomSheetState();
}

class _ReturnItemsBottomSheetState extends State<_ReturnItemsBottomSheet> {
  final _reasonCtrl = TextEditingController();
  late final Map<int, int> _selectedQty;

  @override
  void initState() {
    super.initState();
    _selectedQty = {};
    for (final item in widget.invoice.items) {
      if (item.id != null && item.returnableQuantity > 0) {
        _selectedQty[item.id!] = 0;
      }
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  double get _estimatedRefund {
    var sum = 0.0;
    for (final item in widget.invoice.items) {
      final qty = _selectedQty[item.id] ?? 0;
      if (qty > 0) {
        sum += qty * item.unitPrice;
      }
    }
    return sum;
  }

  bool get _hasAnySelected => _selectedQty.values.any((q) => q > 0);

  Future<void> _submit() async {
    if (!_hasAnySelected) return;
    final ok = await widget.onSubmit(
      itemQuantities: Map<int, int>.from(_selectedQty),
      reason: _reasonCtrl.text.trim(),
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom +
        16;
    final returnableItems = widget.invoice.items
        .where((i) => i.id != null && i.returnableQuantity > 0)
        .toList();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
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
            const SizedBox(height: 14),
            Text(
              'return_items_title'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${'invoice_label'.tr} ${widget.invoice.displayNumber}',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            ...returnableItems.map((item) {
              final id = item.id!;
              final maxQty = item.returnableQuantity;
              final currentQty = _selectedQty[id] ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${'returnable_max_hint'.trParams({'max': '$maxQty'})} • ${_fmt(item.unitPrice)} ${widget.currency}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: currentQty <= 0
                              ? null
                              : () =>
                                    setState(() => _selectedQty[id] = currentQty - 1),
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                        ),
                        Text(
                          '$currentQty',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        IconButton(
                          onPressed: currentQty >= maxQty
                              ? null
                              : () =>
                                    setState(() => _selectedQty[id] = currentQty + 1),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
            TextField(
              controller: _reasonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'return_reason_optional_label'.tr,
                hintText: 'return_reason_hint'.tr,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'return_estimated_refund_label'.tr,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_fmt(_estimatedRefund)} ${widget.currency}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.errorColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Obx(
              () => FilledButton.icon(
                onPressed: (!_hasAnySelected || widget.isSubmittingObs.value)
                    ? null
                    : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.warningColor,
                  foregroundColor: Colors.white,
                ),
                icon: widget.isSubmittingObs.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.assignment_return_outlined),
                label: Text('confirm_return_button'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
