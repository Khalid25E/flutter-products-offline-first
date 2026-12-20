import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/barcode_scanner_view.dart';
import '../../../customers/data/models/customer_model.dart';
import '../../../customers/presentation/views/customers_view.dart';
import '../controllers/pos_controller.dart';
import 'receipt_view.dart';

class PosView extends GetView<PosController> {
  const PosView({super.key});

  static const double tabletBreakpoint = 720;

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('tab_pos'.tr),
        actions: [
          Obx(() {
            if (controller.cartItems.isEmpty) return const SizedBox.shrink();
            return TextButton.icon(
              onPressed: controller.clearCart,
              icon: const Icon(Icons.delete_sweep_outlined, size: 19),
              label: Text('clear_cart'.tr),
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            );
          }),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= tabletBreakpoint;
          if (isWide) {
            return Row(
              key: const Key('pos_tablet_split_view'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 6,
                  child: _buildProductsPane(context, colorScheme),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colorScheme.outlineVariant,
                ),
                Expanded(
                  flex: 4,
                  child: _buildTabletCartPane(context, colorScheme),
                ),
              ],
            );
          }

          return Column(
            children: [
              Expanded(child: _buildProductsPane(context, colorScheme)),
              // Sticky Cart Summary Bar (Mobile)
              Obx(() {
                if (controller.cartItems.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border(
                      top: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'cart_items_count'.trParams({
                                    'count': '${controller.totalItemsCount}',
                                  }),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  '${_fmt(controller.finalTotal)} ${controller.currency}',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 185,
                            child: FilledButton.icon(
                              onPressed: () => _openCartSheet(context),
                              icon: const Icon(
                                Icons.shopping_cart_checkout_rounded,
                              ),
                              label: Text('review_and_checkout'.tr),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProductsPane(BuildContext context, ColorScheme colorScheme) {
    return Column(
      children: [
        // Search + Barcode scan to add directly to cart
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Obx(
            () => Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.searchController,
                    onChanged: controller.updateSearch,
                    decoration: InputDecoration(
                      hintText: 'pos_search_hint'.tr,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: controller.searchQuery.value.isNotEmpty
                          ? IconButton(
                              onPressed: controller.clearSearch,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'scan_barcode'.tr,
                  onPressed: () => _scanAndAdd(context),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                ),
              ],
            ),
          ),
        ),

        // Quick Product Picker List
        Expanded(
          child: Obx(() {
            final products = controller.availableProducts;
            if (products.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: colorScheme.primary.withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'no_products_title'.tr,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final product = products[index];
                final isOutOfStock = product.stockQuantity <= 0;
                final totalBaseInCart = controller.baseUnitsInCartFor(
                  product.localId,
                );
                final baseLabel = product.effectiveBaseUnitName.isNotEmpty
                    ? product.effectiveBaseUnitName
                    : 'unit_base_default'.tr;

                return Card(
                  child: Column(
                    children: [
                      ListTile(
                        onTap: () => controller.addToCart(product),
                        leading: CircleAvatar(
                          backgroundColor:
                              (isOutOfStock
                                      ? colorScheme.error
                                      : (totalBaseInCart > 0
                                            ? AppTheme.successColor
                                            : colorScheme.primary))
                                  .withValues(alpha: 0.14),
                          child: isOutOfStock
                              ? Icon(
                                  Icons.remove_shopping_cart_outlined,
                                  color: colorScheme.error,
                                  size: 20,
                                )
                              : (totalBaseInCart > 0
                                    ? Text(
                                        '$totalBaseInCart',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.successColor,
                                        ),
                                      )
                                    : Icon(
                                        Icons.add_shopping_cart_rounded,
                                        color: colorScheme.primary,
                                        size: 20,
                                      )),
                        ),
                        title: Text(
                          product.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isOutOfStock
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_fmt(product.price)} ${controller.currency} • ${'quantity_prefix'.tr} ${product.stockQuantity}',
                            ),
                            if (isOutOfStock) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.error.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'out_of_stock_badge'.tr,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.error,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        trailing: IconButton.filledTonal(
                          onPressed: isOutOfStock
                              ? null
                              : () => controller.addToCart(product),
                          icon: const Icon(Icons.add_rounded, size: 20),
                        ),
                      ),
                      if (product.hasSecondaryUnit && !isOutOfStock)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => controller.addToCart(
                                    product,
                                    useSecondaryUnit: false,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  child: Text(
                                    '+ $baseLabel (${_fmt(product.price)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton.tonal(
                                  onPressed:
                                      (totalBaseInCart +
                                              product.secondaryUnitFactor! >
                                          product.stockQuantity)
                                      ? null
                                      : () => controller.addToCart(
                                          product,
                                          useSecondaryUnit: true,
                                        ),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  child: Text(
                                    '+ ${product.secondaryUnitName} ×${product.secondaryUnitFactor} (${_fmt(product.secondaryUnitPrice!)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTabletCartPane(BuildContext context, ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      color: colorScheme.primary,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'cart_title'.tr,
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (controller.cartItems.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${controller.totalItemsCount}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: controller.cartItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shopping_cart_outlined,
                                size: 48,
                                color: colorScheme.primary.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'pos_cart_empty_hint'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          MediaQuery.viewInsetsOf(context).bottom + 16,
                        ),
                        child: _buildCartItemsAndControls(
                          context: context,
                          colorScheme: colorScheme,
                        ),
                      ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'final_total_label'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${_fmt(controller.finalTotal)} ${controller.currency}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed:
                          (controller.cartItems.isEmpty ||
                              controller.isCheckingOut.value)
                          ? null
                          : () => _handleCheckout(context),
                      icon: controller.isCheckingOut.value
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: colorScheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.receipt_long_rounded),
                      label: Text('issue_invoice_button'.tr),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartItemsAndControls({
    required BuildContext context,
    required ColorScheme colorScheme,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...controller.cartItems.map(
          (item) => Padding(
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
                            item.isSecondary
                                ? '${item.product.name} (${item.unitLabel} ×${item.unitFactor})'
                                : item.product.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${_fmt(item.lineTotal)} ${controller.currency}',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          controller.decrementQuantity(item.cartKey),
                      icon: const Icon(
                        Icons.remove_circle_outline_rounded,
                      ),
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          controller.incrementQuantity(item.cartKey),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (controller.canGiveDiscount) ...[
          const SizedBox(height: 8),
          TextField(
            controller: controller.discountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            onChanged: controller.updateDiscount,
            decoration: InputDecoration(
              labelText: 'discount_optional_label'.tr,
              hintText: '0',
              prefixIcon: const Icon(Icons.discount_outlined),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'payment_method_label'.tr,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: [
            ChoiceChip(
              avatar: const Icon(Icons.payments_outlined, size: 17),
              label: Text('payment_cash'.tr),
              selected: controller.paymentMethod.value == 'Cash',
              onSelected: (_) => controller.setPaymentMethod('Cash'),
            ),
            if (controller.canSellOnCredit)
              ChoiceChip(
                avatar: const Icon(
                  Icons.person_outline_rounded,
                  size: 17,
                ),
                label: Text('payment_credit'.tr),
                selected: controller.paymentMethod.value == 'Credit',
                onSelected: (_) => controller.setPaymentMethod('Credit'),
              ),
          ],
        ),
        if (controller.paymentMethod.value == 'Credit' &&
            controller.canSellOnCredit) ...[
          const SizedBox(height: 12),
          if (controller.isOnline) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openCustomerPickerDialog(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                      ),
                    ),
                    icon: controller.isLoadingCustomers.value
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.contacts_outlined,
                            size: 18,
                          ),
                    label: Text(
                      controller.selectedCustomer.value != null
                          ? controller.selectedCustomer.value!.name
                          : 'pick_customer_button'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'add_customer'.tr,
                  onPressed: () => _openQuickAddCustomerSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                ),
              ],
            ),
            if (controller.selectedCustomer.value != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: AppTheme.successColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'linked_customer_hint'.trParams({
                          'name': controller.selectedCustomer.value!.name,
                        }),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => controller.selectCustomer(null),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text('cancel'.tr),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: controller.customerNameController,
            onChanged: controller.onCustomerNameTyped,
            decoration: InputDecoration(
              labelText: 'customer_name_label'.tr,
              hintText: 'customer_name_hint'.tr,
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _handleCheckout(
    BuildContext context, {
    BuildContext? sheetContext,
  }) async {
    final result = await controller.checkout();
    if (result == null) return;
    if (sheetContext != null && sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
    if (context.mounted) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ReceiptView(
            invoice: result.invoice,
            storeName: controller.storeName,
            currency: controller.currency,
          ),
        ),
      );
    }
  }

  Future<void> _scanAndAdd(BuildContext context) async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerView()),
    );
    if (scanned != null && scanned.trim().isNotEmpty) {
      controller.addByBarcode(scanned);
    }
  }

  Future<void> _openCartSheet(BuildContext context) async {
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
            child: Obx(
              () => Column(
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
                    'cart_title'.tr,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildCartItemsAndControls(
                    context: sheetContext,
                    colorScheme: colorScheme,
                  ),
                  const Divider(height: 24),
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
                        '${_fmt(controller.finalTotal)} ${controller.currency}',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed:
                        (controller.cartItems.isEmpty ||
                            controller.isCheckingOut.value)
                        ? null
                        : () => _handleCheckout(
                            context,
                            sheetContext: sheetContext,
                          ),
                    icon: controller.isCheckingOut.value
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.receipt_long_rounded),
                    label: Text('issue_invoice_button'.tr),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openQuickAddCustomerSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CustomerFormBottomSheet(
        onSubmit: ({required name, phone, notes}) =>
            controller.quickCreateCustomer(
              name: name,
              phone: phone,
              notes: notes,
            ),
        isSubmittingObs: controller.isCreatingCustomer,
      ),
    );
  }

  Future<void> _openCustomerPickerDialog(BuildContext context) async {
    if (controller.customers.isEmpty) {
      await controller.loadCustomersForPicker();
    }
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<CustomerModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _QuickCustomerPickerSheet(
        customers: controller.customers.toList(),
        currency: controller.currency,
      ),
    );
    if (picked != null) {
      controller.selectCustomer(picked);
    }
  }
}

class _QuickCustomerPickerSheet extends StatefulWidget {
  const _QuickCustomerPickerSheet({
    required this.customers,
    required this.currency,
  });

  final List<CustomerModel> customers;
  final String currency;

  @override
  State<_QuickCustomerPickerSheet> createState() =>
      _QuickCustomerPickerSheetState();
}

class _QuickCustomerPickerSheetState extends State<_QuickCustomerPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom +
        16;

    final filtered = widget.customers.where((c) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false);
    }).toList();

    return SafeArea(
      top: false,
      child: Padding(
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
              'pick_customer_button'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'search_customers_hint'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  'no_customers_title'.tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final customer = filtered[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        customer.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle:
                          customer.phone != null && customer.phone!.isNotEmpty
                          ? Text(
                              customer.phone!,
                              textDirection: TextDirection.ltr,
                            )
                          : null,
                      trailing: customer.hasDebt
                          ? Text(
                              '${_fmt(customer.remainingDebt)} ${widget.currency}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.errorColor,
                              ),
                            )
                          : null,
                      onTap: () => Navigator.of(context).pop(customer),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
