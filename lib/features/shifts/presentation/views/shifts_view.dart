import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/shift_model.dart';
import '../controllers/shift_controller.dart';

class ShiftsView extends GetView<ShiftController> {
  const ShiftsView({super.key});

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDateTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}/${dt.month}/${dt.day} • $h:$m';
  }

  String _fmtRange(DateTimeRange range) =>
      '${range.start.day}/${range.start.month} - ${range.end.day}/${range.end.month}';

  Future<void> _pickDateRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: controller.customDateRange.value,
      helpText: 'select_date_range_help'.tr,
    );
    if (picked != null) {
      await controller.applyDateRange(picked);
    }
  }

  Future<void> _openStartShiftSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _OpenShiftSheet(
        currency: controller.currency,
        isSubmittingObs: controller.isSubmitting,
        onSubmit: ({required openingBalance, notes}) => controller.openShift(
          openingBalance: openingBalance,
          notes: notes,
        ),
      ),
    );
  }

  Future<void> _openCloseShiftSheet(
    BuildContext context,
    CashShiftModel activeShift,
  ) async {
    final closed = await showModalBottomSheet<CashShiftModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CloseShiftSheet(
        shift: activeShift,
        currency: controller.currency,
        isSubmittingObs: controller.isSubmitting,
        onSubmit: ({required actualCash, notes}) =>
            controller.closeCurrentShift(actualCash: actualCash, notes: notes),
      ),
    );

    if (closed != null && context.mounted) {
      await _showReconciliationResultDialog(context, closed);
    }
  }

  Future<void> _showReconciliationResultDialog(
    BuildContext context,
    CashShiftModel closedShift,
  ) async {
    final currency = controller.currency;
    final diff = closedShift.resolvedDifference;
    final Color statusColor;
    final String statusLabel;
    final IconData statusIcon;

    if (closedShift.isBalanced) {
      statusColor = AppTheme.successColor;
      statusLabel = 'shift_status_balanced'.tr;
      statusIcon = Icons.check_circle_rounded;
    } else if (closedShift.isSurplus) {
      statusColor = AppTheme.primaryColor;
      statusLabel = 'shift_status_surplus'.tr;
      statusIcon = Icons.arrow_circle_up_rounded;
    } else {
      statusColor = AppTheme.errorColor;
      statusLabel = 'shift_status_shortage'.tr;
      statusIcon = Icons.warning_amber_rounded;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(statusIcon, color: statusColor),
            const SizedBox(width: 8),
            Expanded(child: Text('shift_z_report_result_title'.tr)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _ShiftLineRow(
              label: 'shift_expected_cash'.tr,
              value: '${_fmt(closedShift.expectedCash)} $currency',
            ),
            _ShiftLineRow(
              label: 'shift_actual_cash'.tr,
              value: '${_fmt(closedShift.actualCash ?? 0)} $currency',
            ),
            const Divider(height: 18),
            _ShiftLineRow(
              label: 'shift_difference_label'.tr,
              value:
                  '${diff > 0 ? '+' : ''}${_fmt(diff)} $currency',
              valueColor: statusColor,
              isBold: true,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('shifts_title'.tr),
        actions: [
          IconButton(
            tooltip: 'retry'.tr,
            onPressed: () => controller.loadShifts(showLoader: false),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value &&
            controller.currentShift.value == null &&
            controller.shiftsHistory.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.isNotEmpty &&
            controller.currentShift.value == null &&
            controller.shiftsHistory.isEmpty) {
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
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 180,
                    child: FilledButton.icon(
                      onPressed: controller.loadShifts,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text('retry'.tr),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final activeShift = controller.currentShift.value;
        final history = controller.closedShifts;
        final currency = controller.currency;

        return RefreshIndicator(
          onRefresh: () => controller.loadShifts(showLoader: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.paddingOf(context).bottom + 28,
            ),
            children: [
              // Active Shift or Open New Shift Card
              if (activeShift == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.point_of_sale_rounded,
                            size: 30,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'shift_no_open_title'.tr,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'shift_no_open_subtitle'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _openStartShiftSheet(context),
                          icon: const Icon(Icons.lock_open_rounded),
                          label: Text('open_new_shift_button'.tr),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.successColor.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.circle,
                                    size: 9,
                                    color: AppTheme.successColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'shift_open_badge'.tr,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.successColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _fmtDateTime(activeShift.openedAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (activeShift.userName != null &&
                            activeShift.userName!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            '${'cashier_label'.tr}: ${activeShift.userName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                        const Divider(height: 22),
                        _ShiftLineRow(
                          label: 'shift_opening_balance'.tr,
                          value: '${_fmt(activeShift.openingBalance)} $currency',
                        ),
                        _ShiftLineRow(
                          label: 'report_cash_sales'.tr,
                          value:
                              '+ ${_fmt(activeShift.cashSalesTotal)} $currency',
                          valueColor: AppTheme.successColor,
                        ),
                        _ShiftLineRow(
                          label: 'report_credit_sales'.tr,
                          value:
                              '${_fmt(activeShift.creditSalesTotal)} $currency',
                          valueColor: AppTheme.warningColor,
                        ),
                        _ShiftLineRow(
                          label: 'shift_debt_collections'.tr,
                          value:
                              '+ ${_fmt(activeShift.customerPaymentsTotal)} $currency',
                          valueColor: AppTheme.successColor,
                        ),
                        _ShiftLineRow(
                          label: 'shift_cash_refunds'.tr,
                          value:
                              '- ${_fmt(activeShift.cashRefundsTotal)} $currency',
                          valueColor: AppTheme.errorColor,
                        ),
                        if (controller.isOwner)
                          _ShiftLineRow(
                            label: 'report_operating_expenses'.tr,
                            value:
                                '- ${_fmt(activeShift.expensesTotal)} $currency',
                            valueColor: const Color(0xFF8B5CF6),
                          ),
                        const Divider(height: 20),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'shift_expected_cash'.tr,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: colorScheme.primary,
                                ),
                              ),
                              Text(
                                '${_fmt(activeShift.expectedCash)} $currency',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () =>
                              _openCloseShiftSheet(context, activeShift),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.errorColor,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.lock_outline_rounded),
                          label: Text('close_shift_z_report_button'.tr),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Previous Shifts History Header + DateRange Filter
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'shift_history_section'.tr,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: Text('date_all'.tr),
                    selected: controller.customDateRange.value == null,
                    onSelected: (_) => controller.applyDateRange(null),
                    visualDensity: VisualDensity.compact,
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      controller.customDateRange.value != null
                          ? _fmtRange(controller.customDateRange.value!)
                          : 'custom_date_range'.tr,
                    ),
                    selected: controller.customDateRange.value != null,
                    onSelected: (_) => _pickDateRange(context),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (history.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'shift_no_history'.tr,
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                )
              else
                ...history.map((shift) {
                  final diff = shift.resolvedDifference;
                  final Color badgeColor;
                  final String badgeLabel;
                  if (shift.isBalanced) {
                    badgeColor = AppTheme.successColor;
                    badgeLabel = 'shift_status_balanced'.tr;
                  } else if (shift.isSurplus) {
                    badgeColor = AppTheme.primaryColor;
                    badgeLabel =
                        '${'shift_status_surplus'.tr} (+${_fmt(diff)} $currency)';
                  } else {
                    badgeColor = AppTheme.errorColor;
                    badgeLabel =
                        '${'shift_status_shortage'.tr} (${_fmt(diff)} $currency)';
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    shift.userName?.isNotEmpty == true
                                        ? shift.userName!
                                        : '${'shift_label'.tr} #${shift.id}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_fmtDateTime(shift.openedAt)}${shift.closedAt != null ? '  →  ${_fmtDateTime(shift.closedAt!)}' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const Divider(height: 18),
                            _ShiftLineRow(
                              label: 'shift_expected_cash'.tr,
                              value: '${_fmt(shift.expectedCash)} $currency',
                            ),
                            _ShiftLineRow(
                              label: 'shift_actual_cash'.tr,
                              value:
                                  '${_fmt(shift.actualCash ?? 0)} $currency',
                            ),
                            if (shift.notes != null && shift.notes!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  shift.notes!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      }),
    );
  }
}

class _ShiftLineRow extends StatelessWidget {
  const _ShiftLineRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 14.5 : 13.5,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15.5 : 13.5,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenShiftSheet extends StatefulWidget {
  const _OpenShiftSheet({
    required this.currency,
    required this.isSubmittingObs,
    required this.onSubmit,
  });

  final String currency;
  final RxBool isSubmittingObs;
  final Future<bool> Function({required double openingBalance, String? notes})
  onSubmit;

  @override
  State<_OpenShiftSheet> createState() => _OpenShiftSheetState();
}

class _OpenShiftSheetState extends State<_OpenShiftSheet> {
  final _formKey = GlobalKey<FormState>();
  final _balanceCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _balanceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double? _parseDouble(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    return double.tryParse(normalized);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final val = _parseDouble(_balanceCtrl.text) ?? 0.0;
    final ok = await widget.onSubmit(
      openingBalance: val,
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
                'open_new_shift_button'.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]')),
                ],
                validator: (raw) {
                  final parsed = _parseDouble(raw ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'val_opening_balance_invalid'.tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'shift_opening_balance'.tr,
                  suffixText: widget.currency,
                  prefixIcon: const Icon(Icons.payments_outlined),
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
                  icon: const Icon(Icons.lock_open_rounded),
                  label: Text('open_new_shift_button'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloseShiftSheet extends StatefulWidget {
  const _CloseShiftSheet({
    required this.shift,
    required this.currency,
    required this.isSubmittingObs,
    required this.onSubmit,
  });

  final CashShiftModel shift;
  final String currency;
  final RxBool isSubmittingObs;
  final Future<CashShiftModel?> Function({
    required double actualCash,
    String? notes,
  })
  onSubmit;

  @override
  State<_CloseShiftSheet> createState() => _CloseShiftSheetState();
}

class _CloseShiftSheetState extends State<_CloseShiftSheet> {
  final _formKey = GlobalKey<FormState>();
  final _actualCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  double? _typedActual;

  @override
  void dispose() {
    _actualCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  double? _parseDouble(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    return double.tryParse(normalized);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final actual = _parseDouble(_actualCtrl.text);
    if (actual == null) return;
    final closed = await widget.onSubmit(
      actualCash: actual,
      notes: _notesCtrl.text.trim(),
    );
    if (closed != null && mounted) {
      Navigator.of(context).pop(closed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom +
        16;

    final previewDiff = _typedActual != null
        ? _typedActual! - widget.shift.expectedCash
        : null;
    final Color? previewColor = previewDiff == null
        ? null
        : (previewDiff.abs() < 0.01
              ? AppTheme.successColor
              : (previewDiff > 0 ? AppTheme.primaryColor : AppTheme.errorColor));
    final String? previewLabel = previewDiff == null
        ? null
        : (previewDiff.abs() < 0.01
              ? 'shift_status_balanced'.tr
              : (previewDiff > 0
                    ? '${'shift_status_surplus'.tr}: +${_fmt(previewDiff)} ${widget.currency}'
                    : '${'shift_status_shortage'.tr}: ${_fmt(previewDiff)} ${widget.currency}'));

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
                'close_shift_z_report_button'.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${'shift_expected_cash'.tr}: ${_fmt(widget.shift.expectedCash)} ${widget.currency}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _actualCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]')),
                ],
                onChanged: (raw) =>
                    setState(() => _typedActual = _parseDouble(raw)),
                validator: (raw) {
                  final parsed = _parseDouble(raw ?? '');
                  if (parsed == null || parsed < 0) {
                    return 'val_actual_cash_invalid'.tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'shift_actual_cash'.tr,
                  suffixText: widget.currency,
                  prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                ),
              ),
              if (previewLabel != null && previewColor != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: previewColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    previewLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: previewColor,
                    ),
                  ),
                ),
              ],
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
                    backgroundColor: AppTheme.errorColor,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.lock_outline_rounded),
                  label: Text('confirm_close_shift_button'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
