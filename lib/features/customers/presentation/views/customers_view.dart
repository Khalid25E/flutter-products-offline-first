import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/customer_model.dart';
import '../controllers/customer_controller.dart';
import 'customer_statement_view.dart';

class CustomersView extends GetView<CustomerController> {
  const CustomersView({super.key});

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!controller.isOwner && !controller.canSellOnCredit) {
      return Scaffold(
        appBar: AppBar(title: Text('customers_and_debts_title'.tr)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 52,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  'err_forbidden'.tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('customers_and_debts_title'.tr),
        actions: [
          IconButton(
            tooltip: 'retry'.tr,
            onPressed: () => controller.fetchCustomers(showLoader: false),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCustomerFormSheet(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text('add_customer'.tr),
      ),
      body: Column(
        children: [
          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: Obx(
                    () => TextField(
                      controller: controller.searchController,
                      onChanged: controller.updateSearch,
                      decoration: InputDecoration(
                        hintText: 'search_customers_hint'.tr,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: controller.searchQuery.value.isNotEmpty
                            ? IconButton(
                                onPressed: controller.clearSearch,
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Obx(
              () => Row(
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.request_quote_outlined, size: 17),
                    label: Text(
                      '${'only_with_debt_filter'.tr} (${controller.debtorsCount})',
                    ),
                    selected: controller.onlyWithDebt.value,
                    onSelected: controller.toggleOnlyWithDebt,
                  ),
                  const Spacer(),
                  if (controller.totalOutstandingDebt > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${'customer_remaining_label'.tr}: ${_fmt(controller.totalOutstandingDebt)} ${controller.currency}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.errorColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Customers List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.customers.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.errorMessage.isNotEmpty &&
                  controller.customers.isEmpty) {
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
                            onPressed: () => controller.fetchCustomers(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text('retry'.tr),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final list = controller.filteredCustomers;
              if (list.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => controller.fetchCustomers(showLoader: false),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 100),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline_rounded,
                                size: 56,
                                color: colorScheme.primary.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'no_customers_title'.tr,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'no_customers_subtitle'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.fetchCustomers(showLoader: false),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    MediaQuery.paddingOf(context).bottom + 96,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final customer = list[index];
                    final hasDebt = customer.hasDebt;

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => CustomerStatementView(
                                customerId: customer.id,
                                initialCustomer: customer,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor:
                                    (hasDebt
                                            ? AppTheme.errorColor
                                            : AppTheme.successColor)
                                        .withValues(alpha: 0.14),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: hasDebt
                                      ? AppTheme.errorColor
                                      : AppTheme.successColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer.name,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    if (customer.phone != null &&
                                        customer.phone!.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.phone_outlined,
                                            size: 14,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            customer.phone!,
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            (hasDebt
                                                    ? AppTheme.errorColor
                                                    : AppTheme.successColor)
                                                .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        hasDebt
                                            ? '${'customer_remaining_label'.tr}: ${_fmt(customer.remainingDebt)} ${controller.currency}'
                                            : 'customer_no_debt_badge'.tr,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: hasDebt
                                              ? AppTheme.errorColor
                                              : AppTheme.successColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _openCustomerFormSheet(
                                      context,
                                      existing: customer,
                                    );
                                  } else if (action == 'delete') {
                                    _confirmDelete(context, customer);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text('edit'.tr),
                                      ],
                                    ),
                                  ),
                                  if (controller.isOwner)
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: colorScheme.error,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'delete'.tr,
                                            style: TextStyle(
                                              color: colorScheme.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _openCustomerFormSheet(
    BuildContext context, {
    CustomerModel? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CustomerFormBottomSheet(
        existing: existing,
        onSubmit: ({required name, phone, notes}) async {
          if (existing == null) {
            final created = await controller.addCustomer(
              name: name,
              phone: phone,
              notes: notes,
            );
            return created != null;
          }
          return controller.editCustomer(
            id: existing.id,
            name: name,
            phone: phone,
            notes: notes,
          );
        },
        isSubmittingObs: controller.isSubmitting,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CustomerModel customer,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('delete_customer_title'.tr),
        content: Text(
          'delete_customer_confirm'.trParams({'name': customer.name}),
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
              minimumSize: const Size(96, 42),
            ),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deleteCustomer(customer.id);
    }
  }
}

class CustomerFormBottomSheet extends StatefulWidget {
  const CustomerFormBottomSheet({
    super.key,
    this.existing,
    required this.onSubmit,
    required this.isSubmittingObs,
  });

  final CustomerModel? existing;
  final Future<bool> Function({
    required String name,
    String? phone,
    String? notes,
  })
  onSubmit;
  final RxBool isSubmittingObs;

  @override
  State<CustomerFormBottomSheet> createState() =>
      _CustomerFormBottomSheetState();
}

class _CustomerFormBottomSheetState extends State<CustomerFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.onSubmit(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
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
                widget.existing == null
                    ? 'add_customer_title'.tr
                    : 'edit_customer_title'.tr,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'val_customer_name_short'.tr;
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'customer_name_label'.tr,
                  hintText: 'customer_name_hint'.tr,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'customer_phone_label'.tr,
                  hintText: 'customer_phone_hint'.tr,
                  prefixIcon: const Icon(Icons.phone_outlined),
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
                () => FilledButton(
                  onPressed: widget.isSubmittingObs.value ? null : _submit,
                  child: widget.isSubmittingObs.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.existing == null
                              ? 'save'.tr
                              : 'save_changes'.tr,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
