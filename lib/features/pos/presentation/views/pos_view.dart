import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
            final heldCount = controller.heldCarts.length;
            final hasCart = controller.cartItems.isNotEmpty;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (heldCount > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: TextButton.icon(
                      key: const Key('pos_held_carts_btn'),
                      onPressed: () => _openHeldCartsSheet(context),
                      style: TextButton.styleFrom(
                        foregroundColor: colorScheme.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: Badge.count(
                        count: heldCount,
                        child: const Icon(Icons.pause_presentation_rounded),
                      ),
                      label: Text('held_carts_button'.tr),
                    ),
                  ),
                if (hasCart) ...[
                  IconButton(
                    key: const Key('pos_hold_cart_btn'),
                    tooltip: 'hold_cart_button'.tr,
                    onPressed: () => controller.holdCurrentCart(),
                    color: colorScheme.primary,
                    icon: const Icon(Icons.pause_circle_outline_rounded),
                  ),
                  IconButton(
                    tooltip: 'clear_cart'.tr,
                    onPressed: controller.clearCart,
                    color: colorScheme.error,
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                ],
              ],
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
                      suffixIcon: controller.hasSearchText.value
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
            final products = controller.visibleProducts;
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

            return NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 250) {
                  controller.loadMoreProducts();
                }
                return false;
              },
              child: ListView.separated(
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
            ),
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
                    if (controller.effectiveDiscount > 0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'subtotal_label'.tr,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${_fmt(controller.subtotal)} ${controller.currency}',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'discount_label'.tr,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.successColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '- ${_fmt(controller.effectiveDiscount)} ${controller.currency}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.successColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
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
                    InkWell(
                      key: Key('cart_qty_${item.cartKey}'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _openQuickQuantityDialog(context, item),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          '${item.quantity}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: colorScheme.primary,
                          ),
                        ),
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: Text('quick_discount_5'.tr),
                selected: controller.selectedDiscountPercent.value == 5,
                onSelected: (_) => controller.applyDiscountPercent(5),
              ),
              ChoiceChip(
                label: Text('quick_discount_10'.tr),
                selected: controller.selectedDiscountPercent.value == 10,
                onSelected: (_) => controller.applyDiscountPercent(10),
              ),
              if (controller.effectiveDiscount > 0)
                ActionChip(
                  avatar: const Icon(Icons.close_rounded, size: 16),
                  label: Text('clear_discount_chip'.tr),
                  onPressed: controller.clearDiscount,
                ),
            ],
          ),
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
        if (controller.paymentMethod.value == 'Cash') ...[
          const SizedBox(height: 12),
          _CashTenderedCard(controller: controller),
        ],
        if (controller.paymentMethod.value == 'Credit' &&
            controller.canSellOnCredit) ...[
          const SizedBox(height: 12),
          if (controller.isOnline || controller.customers.isNotEmpty) ...[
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
                if (controller.isOnline) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'add_customer'.tr,
                    onPressed: () => _openQuickAddCustomerSheet(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ],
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
      MaterialPageRoute(
        builder: (_) => BarcodeScannerView(
          enableContinuousMode: true,
          initialCartCount: controller.totalItemsCount,
          onContinuousScan: controller.scanBarcodeContinuous,
        ),
      ),
    );
    if (scanned != null && scanned.trim().isNotEmpty) {
      controller.addByBarcode(scanned);
    }
  }

  Future<void> _openHeldCartsSheet(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;

    String fmtTime(DateTime dt) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }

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
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
            child: Obx(
              () {
                final heldList = controller.heldCarts;
                return Column(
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
                      'held_carts_sheet_title'.tr,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (heldList.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          'no_held_carts'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 360),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: heldList.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final held = heldList[index];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.schedule_rounded,
                                          size: 16,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          fmtTime(held.heldAt),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'held_cart_items_summary'.trParams({
                                            'count': '${held.totalItemsCount}',
                                          }),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${_fmt(held.total)} ${controller.currency}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (held.customerName.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '${'customer_name_label'.tr}: ${held.customerName}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: FilledButton.tonalIcon(
                                            onPressed: () async {
                                              Navigator.of(sheetContext).pop();
                                              await controller.restoreHeldCart(
                                                held.id,
                                              );
                                            },
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(0, 40),
                                            ),
                                            icon: const Icon(
                                              Icons.restore_rounded,
                                              size: 18,
                                            ),
                                            label: Text(
                                              'restore_cart_button'.tr,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              controller.deleteHeldCart(
                                                held.id,
                                              ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: colorScheme.error,
                                            side: BorderSide(
                                              color: colorScheme.error
                                                  .withValues(alpha: 0.5),
                                            ),
                                            minimumSize: const Size(0, 40),
                                          ),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                          ),
                                          label: Text('delete'.tr),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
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
                  if (controller.effectiveDiscount > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'subtotal_label'.tr,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${_fmt(controller.subtotal)} ${controller.currency}',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'discount_label'.tr,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.successColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '- ${_fmt(controller.effectiveDiscount)} ${controller.currency}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.successColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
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

  Future<void> _openQuickQuantityDialog(
    BuildContext context,
    PosCartItem item,
  ) async {
    final maxAllowed = controller.maxSelectableQuantityFor(item);
    final enteredQty = await showDialog<int>(
      context: context,
      builder: (_) => _QuickQuantityDialog(
        itemName: item.isSecondary
            ? '${item.product.name} (${item.unitLabel})'
            : item.product.name,
        initialQuantity: item.quantity,
        maxAllowed: maxAllowed,
      ),
    );
    if (enteredQty != null) {
      controller.setQuantity(item.cartKey, enteredQty);
    }
  }
}

class _QuickQuantityDialog extends StatefulWidget {
  const _QuickQuantityDialog({
    required this.itemName,
    required this.initialQuantity,
    required this.maxAllowed,
  });

  final String itemName;
  final int initialQuantity;
  final int maxAllowed;

  @override
  State<_QuickQuantityDialog> createState() => _QuickQuantityDialogState();
}

class _QuickQuantityDialogState extends State<_QuickQuantityDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _qtyCtrl;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: '${widget.initialQuantity}');
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  int? _parseQty(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim();
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    return int.tryParse(normalized);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = _parseQty(_qtyCtrl.text);
    if (parsed != null) {
      Navigator.of(context).pop(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text('quick_qty_dialog_title'.tr),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.itemName,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'quick_qty_max_hint'.trParams({'max': '${widget.maxAllowed}'}),
              style: TextStyle(
                fontSize: 12.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _qtyCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
              ],
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                final parsed = _parseQty(value);
                if (parsed == null || parsed <= 0) {
                  return 'val_quick_qty_invalid'.tr;
                }
                if (parsed > widget.maxAllowed) {
                  return 'max_stock_reached_error'.trParams({
                    'qty': '${widget.maxAllowed}',
                  });
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'quick_qty_input_label'.tr,
                prefixIcon: const Icon(Icons.dialpad_rounded),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
          child: Text('ok'.tr),
        ),
      ],
    );
  }
}

class _CashTenderedCard extends StatefulWidget {
  const _CashTenderedCard({required this.controller});

  final PosController controller;

  @override
  State<_CashTenderedCard> createState() => _CashTenderedCardState();
}

class _CashTenderedCardState extends State<_CashTenderedCard> {
  late final TextEditingController _ctrl;
  Worker? _resetWorker;

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    final initial = widget.controller.tenderedAmount.value;
    _ctrl = TextEditingController(
      text: initial == null ? '' : _fmt(initial),
    );
    _resetWorker = ever(widget.controller.cartResetVersion, (_) {
      if (mounted) {
        _ctrl.clear();
      }
    });
  }

  @override
  void dispose() {
    _resetWorker?.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _applyAmount(double amount) {
    final formatted = _fmt(amount);
    _ctrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    widget.controller.setTenderedAmountValue(amount);
  }

  void _clearAmount() {
    _ctrl.clear();
    widget.controller.setTenderedAmountValue(null);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final total = widget.controller.finalTotal;
      final denominations = widget.controller.suggestedCashDenominations();
      final hasInput = widget.controller.hasTenderedInput;
      final isShort = widget.controller.isTenderedShort;
      final change = widget.controller.cashChangeDue;
      final shortage = widget.controller.cashShortageDue;
      final currency = widget.controller.currency;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('cash_tendered_field'),
            controller: _ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textDirection: TextDirection.ltr,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]')),
            ],
            onChanged: widget.controller.updateTenderedAmount,
            decoration: InputDecoration(
              labelText: 'cash_received_optional_label'.tr,
              hintText: _fmt(total),
              prefixIcon: const Icon(Icons.payments_outlined),
              suffixIcon: hasInput
                  ? IconButton(
                      onPressed: _clearAmount,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: Text('${'cash_exact_chip'.tr} (${_fmt(total)})'),
                  onPressed: () => _applyAmount(total),
                ),
                ...denominations.map(
                  (denom) => ActionChip(
                    label: Text(_fmt(denom)),
                    onPressed: () => _applyAmount(denom),
                  ),
                ),
              ],
            ),
          ],
          if (hasInput) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: (isShort ? AppTheme.warningColor : AppTheme.successColor)
                    .withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      (isShort ? AppTheme.warningColor : AppTheme.successColor)
                          .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isShort
                        ? Icons.info_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 18,
                    color: isShort
                        ? AppTheme.warningColor
                        : AppTheme.successColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isShort
                          ? 'cash_shortage_warning_label'.trParams({
                              'amount': '${_fmt(shortage)} $currency',
                            })
                          : 'cash_change_due_label'.trParams({
                              'amount': '${_fmt(change)} $currency',
                            }),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isShort
                            ? AppTheme.warningColor
                            : AppTheme.successColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    });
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
