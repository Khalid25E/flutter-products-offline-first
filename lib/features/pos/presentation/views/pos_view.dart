import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/barcode_scanner_view.dart';
import '../controllers/pos_controller.dart';
import 'receipt_view.dart';

class PosView extends GetView<PosController> {
  const PosView({super.key});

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
      body: Column(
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

          // Quick Product Picker Grid / List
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
                  final inCart = controller.cartItems.firstWhereOrNull(
                    (c) => c.product.localId == product.localId,
                  );

                  return Card(
                    child: ListTile(
                      onTap: () => controller.addToCart(product),
                      leading: CircleAvatar(
                        backgroundColor:
                            (isOutOfStock
                                    ? colorScheme.error
                                    : (inCart != null
                                          ? AppTheme.successColor
                                          : colorScheme.primary))
                                .withValues(alpha: 0.14),
                        child: isOutOfStock
                            ? Icon(
                                Icons.remove_shopping_cart_outlined,
                                color: colorScheme.error,
                                size: 20,
                              )
                            : (inCart != null
                                  ? Text(
                                      '${inCart.quantity}',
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
                  );
                },
              );
            }),
          ),

          // Sticky Cart Summary Bar
          Obx(() {
            if (controller.cartItems.isEmpty) return const SizedBox.shrink();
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
                          icon: const Icon(Icons.shopping_cart_checkout_rounded),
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
      ),
    );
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
                                      item.product.name,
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
                                onPressed: () => controller.decrementQuantity(
                                  item.product.localId,
                                ),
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
                                onPressed: () => controller.incrementQuantity(
                                  item.product.localId,
                                ),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                ),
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
                          onSelected: (_) =>
                              controller.setPaymentMethod('Credit'),
                        ),
                    ],
                  ),
                  if (controller.paymentMethod.value == 'Credit' &&
                      controller.canSellOnCredit) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller.customerNameController,
                      decoration: InputDecoration(
                        labelText: 'customer_name_label'.tr,
                        hintText: 'customer_name_hint'.tr,
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                  ],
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
                        : () async {
                            final result = await controller.checkout();
                            if (result != null && sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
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
                          },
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
}
