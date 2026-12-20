import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../data/models/customer_model.dart';
import '../controllers/customer_controller.dart';
import 'customers_view.dart';

class CustomerStatementView extends StatefulWidget {
  const CustomerStatementView({
    super.key,
    required this.customerId,
    this.initialCustomer,
  });

  final int customerId;
  final CustomerModel? initialCustomer;

  @override
  State<CustomerStatementView> createState() => _CustomerStatementViewState();
}

class _CustomerStatementViewState extends State<CustomerStatementView> {
  late final CustomerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<CustomerController>();
    _controller.activeStatement.value = null;
    _controller.loadStatement(widget.customerId);
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDate(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}/${dt.month}/${dt.day} • $h:$m';
  }

  Future<void> _openEditCustomer(CustomerModel customer) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CustomerFormBottomSheet(
        existing: customer,
        onSubmit: ({required name, phone, notes}) => _controller.editCustomer(
          id: customer.id,
          name: name,
          phone: phone,
          notes: notes,
        ),
        isSubmittingObs: _controller.isSubmitting,
      ),
    );
  }

  Future<void> _openRecordPaymentSheet(
    CustomerModel customer,
    List<InvoiceModel> unpaidInvoices,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RecordPaymentSheet(
        customer: customer,
        currency: _controller.currency,
        unpaidInvoices: unpaidInvoices,
        isSubmittingObs: _controller.isSubmitting,
        onSubmit: ({required amount, invoiceId, notes}) =>
            _controller.recordPayment(
              customerId: customer.id,
              invoiceId: invoiceId,
              amount: amount,
              maxRemainingDebt: customer.remainingDebt,
              notes: notes,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final name =
              _controller.activeStatement.value?.customer.name ??
              widget.initialCustomer?.name ??
              'customer_statement_title'.tr;
          return Text(name);
        }),
        actions: [
          Obx(() {
            final current =
                _controller.activeStatement.value?.customer ??
                widget.initialCustomer;
            if (current == null) return const SizedBox.shrink();
            return IconButton(
              tooltip: 'edit'.tr,
              onPressed: () => _openEditCustomer(current),
              icon: const Icon(Icons.edit_outlined),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (_controller.isLoadingStatement.value &&
            _controller.activeStatement.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (_controller.statementError.isNotEmpty &&
            _controller.activeStatement.value == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 52,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _controller.statementError.value,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 180,
                    child: FilledButton.icon(
                      onPressed: () =>
                          _controller.loadStatement(widget.customerId),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text('retry'.tr),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final statement = _controller.activeStatement.value;
        final customer = statement?.customer ?? widget.initialCustomer;
        if (customer == null) return const SizedBox.shrink();

        final invoices = statement?.creditInvoices ?? const <InvoiceModel>[];
        final payments = statement?.payments ?? const <CustomerPaymentModel>[];
        final unpaidInvoices = invoices
            .where((inv) => !inv.isPaid && inv.serverId != null)
            .toList();
        final currency = _controller.currency;

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _controller.loadStatement(
                  widget.customerId,
                  showLoader: false,
                ),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    // Customer Contact Info + Summary Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (customer.phone != null &&
                                customer.phone!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.phone_outlined,
                                      size: 18,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      customer.phone!,
                                      textDirection: TextDirection.ltr,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (customer.notes != null &&
                                customer.notes!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  customer.notes!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            Row(
                              children: [
                                Expanded(
                                  child: _SummaryMetricBox(
                                    label: 'customer_total_credit_label'.tr,
                                    value:
                                        '${_fmt(customer.totalCredit)} $currency',
                                    color: colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _SummaryMetricBox(
                                    label: 'customer_total_paid_label'.tr,
                                    value:
                                        '${_fmt(customer.totalPaid)} $currency',
                                    color: AppTheme.successColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _SummaryMetricBox(
                                    label: 'customer_remaining_label'.tr,
                                    value:
                                        '${_fmt(customer.remainingDebt)} $currency',
                                    color: customer.hasDebt
                                        ? AppTheme.errorColor
                                        : AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                            if (customer.hasDebt) ...[
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _controller.sendWhatsAppReminder(customer),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF15803D),
                                  side: const BorderSide(
                                    color: Color(0xFF16A34A),
                                  ),
                                  minimumSize: const Size(double.infinity, 46),
                                ),
                                icon: const Icon(Icons.chat_outlined),
                                label: Text('whatsapp_reminder_button'.tr),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Credit Invoices Section
                    Text(
                      'customer_credit_invoices_section'.tr,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (invoices.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'customer_no_credit_invoices'.tr,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...invoices.map(
                        (inv) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${'invoice_label'.tr} ${inv.displayNumber}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        '${_fmt(inv.total)} $currency',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _fmtDate(inv.createdAt),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _BadgePill(
                                        label: inv.isPaid
                                            ? 'status_paid'.tr
                                            : 'status_unpaid_debt'.tr,
                                        color: inv.isPaid
                                            ? AppTheme.successColor
                                            : AppTheme.errorColor,
                                      ),
                                      if (!inv.isPaid)
                                        _BadgePill(
                                          label:
                                              '${'invoice_paid_remaining_label'.trParams({'paid': _fmt(inv.paidAmount), 'remaining': _fmt(inv.remainingAmount)})} $currency',
                                          color: AppTheme.warningColor,
                                        ),
                                      if (inv.isPartiallyReturned)
                                        _BadgePill(
                                          label: 'return_status_partial'.tr,
                                          color: AppTheme.warningColor,
                                        ),
                                      if (inv.isFullyReturned)
                                        _BadgePill(
                                          label: 'return_status_full'.tr,
                                          color: AppTheme.errorColor,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Payments History Section
                    Text(
                      'customer_payments_history_section'.tr,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (payments.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'customer_no_payments'.tr,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...payments.map(
                        (payment) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.successColor
                                    .withValues(alpha: 0.14),
                                child: const Icon(
                                  Icons.payments_outlined,
                                  color: AppTheme.successColor,
                                ),
                              ),
                              title: Text(
                                '${_fmt(payment.amount)} $currency',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.successColor,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_fmtDate(payment.paidAt)),
                                  if (payment.notes != null &&
                                      payment.notes!.isNotEmpty)
                                    Text(payment.notes!),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Sticky Record Payment Button
            if (customer.hasDebt)
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: FilledButton.icon(
                      onPressed: () =>
                          _openRecordPaymentSheet(customer, unpaidInvoices),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.successColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      icon: const Icon(Icons.add_card_rounded),
                      label: Text('record_payment_button'.tr),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _RecordPaymentSheet extends StatefulWidget {
  const _RecordPaymentSheet({
    required this.customer,
    required this.currency,
    required this.unpaidInvoices,
    required this.isSubmittingObs,
    required this.onSubmit,
  });

  final CustomerModel customer;
  final String currency;
  final List<InvoiceModel> unpaidInvoices;
  final RxBool isSubmittingObs;
  final Future<bool> Function({
    required double amount,
    int? invoiceId,
    String? notes,
  })
  onSubmit;

  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<_RecordPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  int? _selectedInvoiceId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  double? _parseAmount(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    return double.tryParse(normalized);
  }

  double get _maxAllowedAmount {
    if (_selectedInvoiceId != null) {
      final match = widget.unpaidInvoices.firstWhereOrNull(
        (inv) => inv.serverId == _selectedInvoiceId,
      );
      if (match != null && match.remainingAmount > 0) {
        return match.remainingAmount;
      }
    }
    return widget.customer.remainingDebt;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = _parseAmount(_amountCtrl.text);
    if (amount == null) return;
    final ok = await widget.onSubmit(
      amount: amount,
      invoiceId: _selectedInvoiceId,
      notes: _notesCtrl.text.trim(),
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

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
        child: Form(
          key: _formKey,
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
                'record_payment_title'.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${'customer_remaining_label'.tr}: ${_fmt(_maxAllowedAmount)} ${widget.currency}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.errorColor,
                ),
              ),
              const SizedBox(height: 14),
              if (widget.unpaidInvoices.isNotEmpty) ...[
                DropdownButtonFormField<int?>(
                  initialValue: _selectedInvoiceId,
                  decoration: InputDecoration(
                    labelText: 'payment_invoice_optional_label'.tr,
                    prefixIcon: const Icon(Icons.receipt_long_outlined),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('payment_general_account_option'.tr),
                    ),
                    ...widget.unpaidInvoices.map(
                      (inv) => DropdownMenuItem<int?>(
                        value: inv.serverId,
                        child: Text(
                          '${inv.displayNumber} (${_fmt(inv.remainingAmount)} ${widget.currency})',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedInvoiceId = val),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]')),
                ],
                validator: (raw) {
                  final val = _parseAmount(raw ?? '');
                  if (val == null || val <= 0) {
                    return 'val_amount_invalid'.tr;
                  }
                  if (val > _maxAllowedAmount + 0.001) {
                    return 'val_payment_exceeds_debt'.tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'payment_amount_label'.tr,
                  suffixText: widget.currency,
                  prefixIcon: const Icon(Icons.payments_outlined),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _amountCtrl.text = _fmt(_maxAllowedAmount);
                    },
                    child: Text('pay_full_amount_chip'.tr),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'notes_optional_label'.tr,
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => FilledButton.icon(
                  onPressed: widget.isSubmittingObs.value ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text('save'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetricBox extends StatelessWidget {
  const _SummaryMetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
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
