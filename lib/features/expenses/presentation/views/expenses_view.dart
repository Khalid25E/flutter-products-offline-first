import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/expense_model.dart';
import '../controllers/expense_controller.dart';

class ExpensesView extends GetView<ExpenseController> {
  const ExpensesView({super.key});

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  String _fmtDate(DateTime dt) => '${dt.year}/${dt.month}/${dt.day}';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('expenses_title'.tr)),
      body: Obx(() {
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
                const SizedBox(height: 110),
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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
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
                  subtitle: Text(
                    [
                      if (expense.category != null &&
                          expense.category!.isNotEmpty)
                        expense.category!,
                      _fmtDate(expense.expenseDate),
                    ].join(' • '),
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
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddExpenseSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('add_expense'.tr),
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
      await controller.deleteExpense(expense.id);
    }
  }

  Future<void> _openAddExpenseSheet(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    double? parseDouble(String raw) {
      const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
      var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
      for (var i = 0; i < arabicDigits.length; i++) {
        normalized = normalized.replaceAll(arabicDigits[i], i.toString());
      }
      return double.tryParse(normalized);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'add_expense_title'.tr,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: titleCtrl,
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
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) {
                    final val = parseDouble(v ?? '');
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
                  controller: categoryCtrl,
                  decoration: InputDecoration(
                    labelText: 'expense_category_optional'.tr,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  decoration: InputDecoration(
                    labelText: 'notes_optional_label'.tr,
                    prefixIcon: const Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 20),
                Obx(
                  () => FilledButton(
                    onPressed: controller.isSubmitting.value
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            final amount = parseDouble(amountCtrl.text)!;
                            final ok = await controller.addExpense(
                              title: titleCtrl.text.trim(),
                              category: categoryCtrl.text.trim(),
                              amount: amount,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ok && sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                    child: Text('save'.tr),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    titleCtrl.dispose();
    categoryCtrl.dispose();
    amountCtrl.dispose();
    notesCtrl.dispose();
  }
}
