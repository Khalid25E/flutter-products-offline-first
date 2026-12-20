import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../data/models/purchase_model.dart';
import '../controllers/purchase_controller.dart';

class PurchasesView extends GetView<PurchaseController> {
  const PurchasesView({super.key});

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
        title: Text('purchases_title'.tr),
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
            Expanded(
              child: _buildBody(context, colorScheme),
            ),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddPurchaseSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('add_purchase'.tr),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme colorScheme) {
    if (controller.isLoading.value && controller.purchases.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.errorMessage.isNotEmpty && controller.purchases.isEmpty) {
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
                  onPressed: controller.fetchPurchases,
                  child: Text('retry'.tr),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.purchases.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => controller.fetchPurchases(showLoader: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 54,
                    color: colorScheme.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'no_purchases_title'.tr,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'no_purchases_subtitle'.tr,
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
      onRefresh: () => controller.fetchPurchases(showLoader: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
        itemCount: controller.purchases.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final purchase = controller.purchases[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          purchase.supplierName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${_fmt(purchase.totalAmount)} ${controller.currency}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'delete'.tr,
                        onPressed: () => _confirmDelete(context, purchase),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: colorScheme.error,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '${purchase.displayNumber} • ${_fmtDate(purchase.createdAt)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (purchase.isPendingSync) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withValues(
                              alpha: 0.14,
                            ),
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
                  if (purchase.items.isNotEmpty) ...[
                    const Divider(height: 18),
                    ...purchase.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${item.productName} × ${item.quantity}',
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                            Text(
                              '${_fmt(item.lineTotal)} ${controller.currency}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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
    PurchaseModel purchase,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('delete_purchase_title'.tr),
        content: Text('delete_purchase_confirm'.tr),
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
      await controller.deletePurchase(purchase);
    }
  }

  Future<void> _openAddPurchaseSheet(BuildContext context) async {
    final products = Get.isRegistered<ProductController>()
        ? Get.find<ProductController>().products
              .where((p) => p.serverId != null)
              .toList()
        : const <ProductModel>[];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddPurchaseSheet(
        controller: controller,
        products: products,
      ),
    );
  }
}

class _AddPurchaseSheet extends StatefulWidget {
  const _AddPurchaseSheet({
    required this.controller,
    required this.products,
  });

  final PurchaseController controller;
  final List<ProductModel> products;

  @override
  State<_AddPurchaseSheet> createState() => _AddPurchaseSheetState();
}

class _AddPurchaseSheetState extends State<_AddPurchaseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _supplierController = TextEditingController();
  final _notesController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _costController = TextEditingController();
  final _customNameController = TextEditingController();

  ProductModel? _selectedProduct;
  final List<PurchaseItemModel> _draftItems = [];

  @override
  void dispose() {
    _supplierController.dispose();
    _notesController.dispose();
    _qtyController.dispose();
    _costController.dispose();
    _customNameController.dispose();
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

  int? _parseInt(String raw) => int.tryParse(_parseDouble(raw)?.toInt().toString() ?? raw.trim());

  void _addDraftItem() {
    final name = _selectedProduct?.name ?? _customNameController.text.trim();
    final qty = _parseInt(_qtyController.text) ?? 0;
    final cost = _parseDouble(_costController.text) ?? -1;

    if (name.isEmpty || qty <= 0 || cost < 0) return;

    setState(() {
      _draftItems.add(
        PurchaseItemModel(
          productId: _selectedProduct?.serverId,
          productName: name,
          quantity: qty,
          unitCost: cost,
        ),
      );
      _selectedProduct = null;
      _customNameController.clear();
      _qtyController.text = '1';
      _costController.clear();
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_draftItems.isEmpty) {
      Get.snackbar(
        'warning_title'.tr,
        'purchase_items_required'.tr,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    final ok = await widget.controller.addPurchase(
      supplierName: _supplierController.text.trim(),
      notes: _notesController.text.trim(),
      items: _draftItems,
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
              'add_purchase_title'.tr,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _supplierController,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'val_supplier_required'.tr
                  : null,
              decoration: InputDecoration(
                labelText: 'supplier_name_label'.tr,
                hintText: 'supplier_name_hint'.tr,
                prefixIcon: const Icon(Icons.local_shipping_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              decoration: InputDecoration(
                labelText: 'notes_optional_label'.tr,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const Divider(height: 24),
            Text(
              'purchase_add_item_section'.tr,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (widget.products.isNotEmpty)
              DropdownButtonFormField<ProductModel?>(
                initialValue: _selectedProduct,
                decoration: InputDecoration(
                  labelText: 'select_product_label'.tr,
                  prefixIcon: const Icon(Icons.inventory_2_outlined),
                ),
                items: [
                  DropdownMenuItem<ProductModel?>(
                    value: null,
                    child: Text('custom_item_option'.tr),
                  ),
                  ...widget.products.map(
                    (p) => DropdownMenuItem<ProductModel?>(
                      value: p,
                      child: Text(p.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedProduct = value;
                    if (value != null && value.costPrice > 0) {
                      _costController.text = value.costPrice.toString();
                    }
                  });
                },
              ),
            if (_selectedProduct == null) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _customNameController,
                decoration: InputDecoration(
                  labelText: 'product_name_label'.tr,
                  prefixIcon: const Icon(Icons.label_outline_rounded),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'qty_short'.tr,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _costController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'cost_price_label'.tr,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _addDraftItem,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (_draftItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._draftItems.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Card(
                  child: ListTile(
                    dense: true,
                    title: Text('${item.productName} × ${item.quantity}'),
                    subtitle: Text(
                      '${item.lineTotal.toStringAsFixed(0)} ${widget.controller.currency}',
                    ),
                    trailing: IconButton(
                      onPressed: () =>
                          setState(() => _draftItems.removeAt(idx)),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: colorScheme.error,
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 20),
            Obx(
              () => FilledButton(
                onPressed: widget.controller.isSubmitting.value
                    ? null
                    : _submit,
                child: widget.controller.isSubmitting.value
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Text('save'.tr),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
