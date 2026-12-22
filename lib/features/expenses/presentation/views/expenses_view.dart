import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';

class ExpensesView extends GetView<ExpenseController> {
  const ExpensesView({super.key});

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDate(DateTime dt) => '${dt.year}/${dt.month}/${dt.day}';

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('expenses_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'sync_button'.tr,
              onPressed: controller.isSyncing.value
                  ? null
                  : () => controller.syncPending(showFeedback: true),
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
        return Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                children: [
                  FilterChip(
                    label: Text('date_all'.tr),
                    selected: controller.customDateRange.value == null,
                    onSelected: (_) => controller.applyDateRange(null),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 8),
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
            ),
            Expanded(child: _buildBody(context, colorScheme)),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddExpenseSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('add_expense'.tr),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme colorScheme) {
    if (controller.isLoading.value && controller.expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.errorMessage.isNotEmpty && controller.expenses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 46,
                color: colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage.value,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 170,
                child: FilledButton(
                  onPressed: controller.fetchExpenses,
                  child: Text('retry'.tr),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.expenses.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => controller.fetchExpenses(showLoader: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.money_off_csred_rounded,
                    size: 54,
                    color: colorScheme.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'no_expenses_title'.tr,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'no_expenses_subtitle'.tr,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.fetchExpenses(showLoader: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
        itemCount: controller.expenses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final expense = controller.expenses[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colorScheme.error.withValues(alpha: 0.12),
                child: Icon(
                  Icons.receipt_outlined,
                  color: colorScheme.error,
                ),
              ),
              title: Text(
                expense.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (expense.category != null &&
                          expense.category!.isNotEmpty)
                        expense.category!,
                      _fmtDate(expense.expenseDate),
                    ].join(' • '),
                  ),
                  if (expense.isPendingSync) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.warningColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'badge_pending_create'.tr,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.warningColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_fmt(expense.amount)} ${controller.currency}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.error,
                    ),
                  ),
                  IconButton(
                    tooltip: 'delete'.tr,
                    onPressed: () => _confirmDelete(context, expense),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colorScheme.error,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseModel expense,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('delete_expense_title'.tr),
        content: Text(
          'delete_expense_confirm'.trParams({'title': expense.title}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(88, 42),
            ),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteExpense(expense);
    }
  }

  Future<void> _openAddExpenseSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddExpenseSheet(controller: controller),
    );
  }
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({required this.controller});

  final ExpenseController controller;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _categoryCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double? _parseDouble(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
      normalized = normalized.replaceAll(persianDigits[i], i.toString());
    }
    return double.tryParse(normalized);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = _parseDouble(_amountCtrl.text);
    if (amount == null || amount <= 0) return;

    final rawCategory = _categoryCtrl.text.trim();
    final rawNotes = _notesCtrl.text.trim();
    final ok = await widget.controller.addExpense(
      title: _titleCtrl.text.trim(),
      category: rawCategory.isEmpty ? null : rawCategory,
      amount: amount,
      notes: rawNotes.isEmpty ? null : rawNotes,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'add_expense_title'.tr,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'val_expense_title_required'.tr
                    : null,
                decoration: InputDecoration(
                  labelText: 'expense_title_label'.tr,
                  hintText: 'expense_title_hint'.tr,
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹.,٫]')),
                ],
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final val = _parseDouble(v ?? '');
                  if (val == null || val <= 0) {
                    return 'val_amount_invalid'.tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'amount_label'.tr,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'expense_category_optional'.tr,
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'notes_optional_label'.tr,
                  prefixIcon: const Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Obx(
                () => FilledButton(
                  onPressed: widget.controller.isSubmitting.value
                      ? null
                      : _submit,
                  child: Text('save'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
