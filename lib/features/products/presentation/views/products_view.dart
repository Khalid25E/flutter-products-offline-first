import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/barcode_scanner_view.dart';
import '../../../categories/data/models/category_model.dart';
import '../../../categories/presentation/controllers/category_controller.dart';
import '../../data/models/product_model.dart';
import '../controllers/product_controller.dart';

class ProductsView extends GetView<ProductController> {
  const ProductsView({
    super.key,
    this.embedded = false,
    this.readOnly = false,
  });

  final bool embedded;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canManage = !readOnly && controller.canManageProducts;
    final canDelete = !readOnly && controller.canDeleteProducts;
    final canViewCost = controller.canViewCostAndProfit;
    final categoryController = Get.isRegistered<CategoryController>()
        ? Get.find<CategoryController>()
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(controller.isOwner ? 'inventory_title'.tr : 'products_title'.tr),
            if (!embedded && controller.userEmail.isNotEmpty)
              Text(
                controller.userEmail,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          if (controller.isOwner)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: TextButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.categories),
                icon: const Icon(Icons.category_outlined, size: 19),
                label: Text('categories_title'.tr),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                ),
              ),
            ),
          if (!embedded)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: Text('logout'.tr),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.error,
                ),
              ),
            ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.products.isEmpty) {
          return const _LoadingState();
        }

        if (controller.errorMessage.isNotEmpty && controller.products.isEmpty) {
          return _ErrorState(
            message: controller.errorMessage.value,
            onRetry: () => controller.fetchProducts(),
          );
        }

        final visibleItems = controller.visibleProducts;
        final categories =
            categoryController?.categories.toList() ?? const <CategoryModel>[];
        final isFiltering =
            controller.searchQuery.value.trim().isNotEmpty ||
            controller.selectedCategoryId.value != null ||
            controller.lowStockOnly.value ||
            controller.expiringSoonOnly.value;

        return Column(
          children: [
            // Search bar + Barcode scanner button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller.searchController,
                      onChanged: controller.updateSearch,
                      decoration: InputDecoration(
                        hintText: 'search_products_hint'.tr,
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
                  IconButton.filledTonal(
                    tooltip: 'scan_barcode'.tr,
                    onPressed: () => _scanBarcodeForSearch(context),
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

            // Category Filter Chips + Low Stock Filter
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text('all_categories'.tr),
                      selected:
                          controller.selectedCategoryId.value == null &&
                          !controller.lowStockOnly.value &&
                          !controller.expiringSoonOnly.value,
                      onSelected: (_) {
                        controller.selectCategory(null);
                        if (controller.lowStockOnly.value) {
                          controller.toggleLowStockOnly();
                        }
                        if (controller.expiringSoonOnly.value) {
                          controller.toggleExpiringSoonOnly();
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      avatar: const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppTheme.warningColor,
                      ),
                      label: Text('low_stock_only'.tr),
                      selected: controller.lowStockOnly.value,
                      onSelected: (_) => controller.toggleLowStockOnly(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      avatar: const Icon(
                        Icons.event_busy_outlined,
                        size: 16,
                        color: AppTheme.errorColor,
                      ),
                      label: Text('expiring_soon_filter'.tr),
                      selected: controller.expiringSoonOnly.value,
                      onSelected: (_) => controller.toggleExpiringSoonOnly(),
                    ),
                  ),
                  ...categories.where((c) => c.serverId != null).map((cat) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(cat.name),
                        selected:
                            controller.selectedCategoryId.value == cat.serverId,
                        onSelected: (_) => controller.selectCategory(
                          controller.selectedCategoryId.value == cat.serverId
                              ? null
                              : cat.serverId,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Sync Stats Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _SyncStatsBar(
                totalCount: controller.totalCount,
                syncedCount: controller.syncedCount,
                pendingCount: controller.pendingCount.value,
                isSyncing: controller.isSyncing.value,
                onSync: () async {
                  await controller.sync(showFeedback: true);
                  await categoryController?.sync();
                },
              ),
            ),

            Expanded(
              child: visibleItems.isEmpty
                  ? RefreshIndicator(
                      onRefresh: () async {
                        await controller.sync();
                        await categoryController?.sync();
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 80),
                          _EmptyState(
                            canManage: canManage,
                            isSearchResult: isFiltering,
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await controller.sync();
                        await categoryController?.sync();
                      },
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 250) {
                            controller.loadMoreProducts();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                          itemCount: visibleItems.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final product = visibleItems[index];
                            return _ProductCard(
                              product: product,
                              currency: controller.currency,
                              canManage: canManage,
                              canDelete: canDelete,
                              canViewCost: canViewCost,
                              onEdit: () => _openProductSheet(
                                context,
                                product: product,
                                categories: categories,
                                canViewCost: canViewCost,
                              ),
                              onDelete: () => _showDualDeleteDialog(
                                context,
                                product,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        );
      }),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () {
                final categories =
                    categoryController?.categories.toList() ??
                    const <CategoryModel>[];
                _openProductSheet(
                  context,
                  categories: categories,
                  canViewCost: canViewCost,
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: Text('add_product'.tr),
            )
          : null,
    );
  }

  Future<void> _scanBarcodeForSearch(BuildContext context) async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerView()),
    );
    if (scanned != null && scanned.trim().isNotEmpty) {
      controller.applyBarcodeSearch(scanned);
    }
  }

  Future<void> _openProductSheet(
    BuildContext context, {
    ProductModel? product,
    List<CategoryModel> categories = const [],
    bool canViewCost = true,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ProductFormSheet(
        controller: controller,
        product: product,
        categories: categories,
        canViewCost: canViewCost,
      ),
    );
  }

  Future<void> _showDualDeleteDialog(
    BuildContext context,
    ProductModel product,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final choice = await showDialog<_DeleteOption>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: colorScheme.error),
            const SizedBox(width: 8),
            Text('delete_product_title'.tr),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'delete_product_choose'.trParams({'name': product.name}),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            _DeleteChoiceTile(
              icon: Icons.phonelink_erase_rounded,
              color: AppTheme.warningColor,
              title: 'delete_local_title'.tr,
              subtitle: 'delete_local_subtitle'.tr,
              onTap: () => Navigator.of(dialogContext).pop(_DeleteOption.local),
            ),
            const SizedBox(height: 10),
            _DeleteChoiceTile(
              icon: Icons.delete_forever_rounded,
              color: colorScheme.error,
              title: 'delete_permanent_title'.tr,
              subtitle: 'delete_permanent_subtitle'.tr,
              onTap: () =>
                  Navigator.of(dialogContext).pop(_DeleteOption.permanent),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('cancel'.tr),
          ),
        ],
      ),
    );

    if (choice == _DeleteOption.local) {
      await controller.deleteLocallyOnly(product);
    } else if (choice == _DeleteOption.permanent) {
      await controller.deletePermanently(product);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('logout'.tr),
        content: Text('logout_confirm_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              minimumSize: const Size(110, 42),
            ),
            child: Text('logout'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.logout();
    }
  }
}

enum _DeleteOption { local, permanent }

class _DeleteChoiceTile extends StatelessWidget {
  const _DeleteChoiceTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncStatsBar extends StatefulWidget {
  const _SyncStatsBar({
    required this.totalCount,
    required this.syncedCount,
    required this.pendingCount,
    required this.isSyncing,
    required this.onSync,
  });

  final int totalCount;
  final int syncedCount;
  final int pendingCount;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  State<_SyncStatsBar> createState() => _SyncStatsBarState();
}

class _SyncStatsBarState extends State<_SyncStatsBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isSyncing) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _SyncStatsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSyncing && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!widget.isSyncing && _spinController.isAnimating) {
      _spinController.stop();
      _spinController.reset();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatPill(
                      label: 'stat_total'.tr,
                      count: widget.totalCount,
                      dotColor: colorScheme.primary,
                    ),
                    _StatPill(
                      label: 'stat_synced'.tr,
                      count: widget.syncedCount,
                      dotColor: AppTheme.successColor,
                    ),
                    _StatPill(
                      label: 'stat_pending'.tr,
                      count: widget.pendingCount,
                      dotColor: AppTheme.warningColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: widget.isSyncing ? null : widget.onSync,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: RotationTransition(
                  turns: _spinController,
                  child: const Icon(Icons.sync_rounded, size: 17),
                ),
                label: Text(
                  widget.isSyncing ? 'syncing_label'.tr : 'sync_button'.tr,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.count,
    required this.dotColor,
  });

  final String label;
  final int count;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 13.5,
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  const _SyncStatusBadge({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label, IconData icon) = switch (status) {
      SyncStatus.synced => (
        AppTheme.successColor,
        'badge_synced'.tr,
        Icons.cloud_done_outlined,
      ),
      SyncStatus.pendingCreate => (
        AppTheme.warningColor,
        'badge_pending_create'.tr,
        Icons.cloud_upload_outlined,
      ),
      SyncStatus.pendingUpdate => (
        const Color(0xFF1D4ED8),
        'badge_pending_update'.tr,
        Icons.sync_problem_outlined,
      ),
      SyncStatus.pendingDelete => (
        AppTheme.errorColor,
        'badge_pending_delete'.tr,
        Icons.delete_outline_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'loading_products'.tr,
            style: TextStyle(
              fontSize: 16,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: 36,
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 180,
                child: FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('retry'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.canManage,
    required this.isSearchResult,
  });

  final bool canManage;
  final bool isSearchResult;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSearchResult
                    ? Icons.search_off_rounded
                    : Icons.shopping_basket_outlined,
                size: 42,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isSearchResult
                  ? 'no_search_results'.tr
                  : 'no_products_title'.tr,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isSearchResult
                  ? 'no_search_results_subtitle'.tr
                  : (canManage
                        ? 'no_products_subtitle'.tr
                        : 'no_products_cashier_subtitle'.tr),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.currency,
    required this.canManage,
    required this.canDelete,
    required this.canViewCost,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final String currency;
  final bool canManage;
  final bool canDelete;
  final bool canViewCost;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _formatPrice(double price) {
    if (price == price.roundToDouble()) {
      return price.toStringAsFixed(0);
    }
    return price.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color:
                    (product.isLowStock
                            ? AppTheme.warningColor
                            : colorScheme.primary)
                        .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                product.isLowStock
                    ? Icons.warning_amber_rounded
                    : Icons.inventory_2_outlined,
                color: product.isLowStock
                    ? AppTheme.warningColor
                    : colorScheme.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (product.categoryName != null ||
                      product.barcode != null) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (product.categoryName != null)
                          Text(
                            product.categoryName!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.secondary,
                            ),
                          ),
                        if (product.barcode != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                product.barcode!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _InfoTag(
                        text:
                            '${'price_prefix'.tr} ${_formatPrice(product.price)} $currency',
                        color: colorScheme.primary,
                      ),
                      if (canViewCost && product.costPrice > 0)
                        _InfoTag(
                          text:
                              '${'cost_prefix'.tr} ${_formatPrice(product.costPrice)} $currency',
                          color: colorScheme.onSurfaceVariant,
                        ),
                      _InfoTag(
                        text: '${'quantity_prefix'.tr} ${product.stockQuantity}',
                        color: product.isLowStock
                            ? AppTheme.warningColor
                            : colorScheme.secondary,
                      ),
                      if (product.isLowStock)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 13,
                                color: AppTheme.warningColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'low_stock_badge'.tr,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.warningColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (product.isExpired)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.errorColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.event_busy_rounded,
                                size: 13,
                                color: AppTheme.errorColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'product_expired_badge'.tr,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (product.isExpiringSoon)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: AppTheme.warningColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'product_expiring_days_badge'.trParams({
                                  'days': '${product.daysUntilExpiry ?? 0}',
                                }),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.warningColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (product.hasSecondaryUnit)
                        _InfoTag(
                          text:
                              '${product.secondaryUnitName} (${product.secondaryUnitFactor}) = ${_formatPrice(product.secondaryUnitPrice!)} $currency',
                          color: colorScheme.primary,
                        ),
                      _SyncStatusBadge(status: product.syncStatus),
                    ],
                  ),
                ],
              ),
            ),
            if (canManage)
              IconButton(
                onPressed: onEdit,
                tooltip: 'edit'.tr,
                icon: Icon(
                  Icons.edit_outlined,
                  color: colorScheme.primary,
                ),
              ),
            if (canDelete)
              IconButton(
                onPressed: onDelete,
                tooltip: 'delete'.tr,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ProductFormSheet extends StatefulWidget {
  const _ProductFormSheet({
    required this.controller,
    this.product,
    this.categories = const [],
    this.canViewCost = true,
  });

  final ProductController controller;
  final ProductModel? product;
  final List<CategoryModel> categories;
  final bool canViewCost;

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _stockController;
  late final TextEditingController _minAlertController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _unitNameController;
  late final TextEditingController _secUnitNameController;
  late final TextEditingController _secUnitFactorController;
  late final TextEditingController _secUnitPriceController;
  int? _selectedCategoryId;
  DateTime? _expiryDate;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _priceController = TextEditingController(
      text: _formatInitialNumber(product?.price),
    );
    _costPriceController = TextEditingController(
      text: (product != null && product.costPrice > 0)
          ? _formatInitialNumber(product.costPrice)
          : '',
    );
    _stockController = TextEditingController(
      text: product != null ? '${product.stockQuantity}' : '0',
    );
    _minAlertController = TextEditingController(
      text: product != null ? '${product.minStockAlert}' : '5',
    );
    _barcodeController = TextEditingController(text: product?.barcode ?? '');
    _unitNameController = TextEditingController(text: product?.unitName ?? '');
    _secUnitNameController = TextEditingController(
      text: product?.secondaryUnitName ?? '',
    );
    _secUnitFactorController = TextEditingController(
      text: product?.secondaryUnitFactor != null
          ? '${product!.secondaryUnitFactor}'
          : '',
    );
    _secUnitPriceController = TextEditingController(
      text: _formatInitialNumber(product?.secondaryUnitPrice),
    );
    _expiryDate = product?.expiryDate;
    final validCategoryIds = widget.categories
        .where((c) => c.serverId != null)
        .map((c) => c.serverId!)
        .toSet();
    if (product?.categoryId != null &&
        validCategoryIds.contains(product!.categoryId)) {
      _selectedCategoryId = product.categoryId;
    }
  }

  String _formatInitialNumber(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _costPriceController.dispose();
    _stockController.dispose();
    _minAlertController.dispose();
    _barcodeController.dispose();
    _unitNameController.dispose();
    _secUnitNameController.dispose();
    _secUnitFactorController.dispose();
    _secUnitPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = _expiryDate ?? now.add(const Duration(days: 90));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 15),
    );
    if (picked != null && mounted) {
      setState(() => _expiryDate = picked);
    }
  }

  String _normalizeDigits(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    return normalized;
  }

  double? _parseDouble(String raw) => double.tryParse(_normalizeDigits(raw));

  int? _parseInt(String raw) => int.tryParse(_normalizeDigits(raw));

  Future<void> _scanBarcode() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerView()),
    );
    if (scanned != null && scanned.trim().isNotEmpty && mounted) {
      setState(() {
        _barcodeController.text = scanned.trim();
      });
    }
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final name = _nameController.text.trim();
    final price = _parseDouble(_priceController.text);
    if (price == null || price <= 0) return;

    final costRaw = _costPriceController.text.trim();
    final costPrice = costRaw.isEmpty ? 0.0 : (_parseDouble(costRaw) ?? 0.0);
    final stockQty = _parseInt(_stockController.text) ?? 0;
    final minAlert = _parseInt(_minAlertController.text) ?? 5;
    final barcode = _barcodeController.text.trim();
    final unitName = _unitNameController.text.trim();
    final secUnitName = _secUnitNameController.text.trim();
    final secUnitFactor = _parseInt(_secUnitFactorController.text);
    final secUnitPrice = _parseDouble(_secUnitPriceController.text);

    String? selectedCatName;
    if (_selectedCategoryId != null) {
      for (final c in widget.categories) {
        if (c.serverId == _selectedCategoryId) {
          selectedCatName = c.name;
          break;
        }
      }
    }

    final bool success;
    if (_isEditing) {
      success = await widget.controller.editProduct(
        widget.product!,
        name,
        price,
        newCostPrice: costPrice,
        newStockQuantity: stockQty,
        newMinStockAlert: minAlert,
        newBarcode: barcode,
        updateBarcode: true,
        newExpiryDate: _expiryDate,
        updateExpiryDate: true,
        newUnitName: unitName,
        updateUnitName: true,
        newSecondaryUnitName: secUnitName,
        newSecondaryUnitFactor: secUnitFactor,
        newSecondaryUnitPrice: secUnitPrice,
        updateSecondaryUnit: true,
        newCategoryId: _selectedCategoryId,
        newCategoryName: selectedCatName,
        updateCategory: true,
      );
    } else {
      success = await widget.controller.addProduct(
        name,
        price,
        costPrice: costPrice,
        stockQuantity: stockQty,
        minStockAlert: minAlert,
        barcode: barcode.isEmpty ? null : barcode,
        expiryDate: _expiryDate,
        unitName: unitName.isEmpty ? null : unitName,
        secondaryUnitName: secUnitName.isEmpty ? null : secUnitName,
        secondaryUnitFactor: secUnitFactor,
        secondaryUnitPrice: secUnitPrice,
        categoryId: _selectedCategoryId,
        categoryName: selectedCatName,
      );
    }

    if (success && mounted) {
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
    final selectableCategories = widget.categories
        .where((c) => c.serverId != null)
        .toList();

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
            const SizedBox(height: 16),
            Text(
              _isEditing ? 'edit_product_title'.tr : 'add_product_title'.tr,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'val_product_name_required'.tr;
                }
                if (value.trim().length < 2) {
                  return 'val_product_name_short'.tr;
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'product_name_label'.tr,
                hintText: 'product_name_hint'.tr,
                prefixIcon: const Icon(Icons.label_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int?>(
              initialValue: _selectedCategoryId,
              decoration: InputDecoration(
                labelText: 'category_label'.tr,
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text('no_category'.tr),
                ),
                ...selectableCategories.map(
                  (cat) => DropdownMenuItem<int?>(
                    value: cat.serverId,
                    child: Text(cat.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _selectedCategoryId = value),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[0-9٠-٩.,٫]'),
                      ),
                    ],
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'val_price_required'.tr;
                      final parsed = _parseDouble(text);
                      if (parsed == null || parsed <= 0) {
                        return 'val_price_invalid'.tr;
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'sale_price_label'.tr,
                      hintText: 'price_hint'.tr,
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                  ),
                ),
                if (widget.canViewCost) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _costPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9٠-٩.,٫]'),
                        ),
                      ],
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        final parsed = _parseDouble(text);
                        if (parsed == null || parsed < 0) {
                          return 'val_cost_price_invalid'.tr;
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'cost_price_label'.tr,
                        hintText: 'cost_price_hint'.tr,
                        prefixIcon: const Icon(Icons.shopping_bag_outlined),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
                    ],
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      final parsed = _parseInt(value ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'val_quantity_invalid'.tr;
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'stock_quantity_label'.tr,
                      hintText: 'stock_quantity_hint'.tr,
                      prefixIcon: const Icon(Icons.inventory_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minAlertController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]')),
                    ],
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      final parsed = _parseInt(value ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'val_min_stock_invalid'.tr;
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'min_stock_alert_label'.tr,
                      hintText: 'min_stock_alert_hint'.tr,
                      prefixIcon: const Icon(Icons.notifications_active_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _barcodeController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'barcode_label'.tr,
                hintText: 'barcode_hint'.tr,
                prefixIcon: const Icon(Icons.qr_code_2_rounded),
                suffixIcon: IconButton(
                  tooltip: 'scan_barcode'.tr,
                  onPressed: _scanBarcode,
                  icon: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Optional Expiry Date Picker
            InkWell(
              onTap: _pickExpiryDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'expiry_date_optional_label'.tr,
                  prefixIcon: const Icon(Icons.event_outlined),
                  suffixIcon: _expiryDate != null
                      ? IconButton(
                          tooltip: 'cancel'.tr,
                          onPressed: () => setState(() => _expiryDate = null),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
                child: Text(
                  _expiryDate != null
                      ? '${_expiryDate!.year}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.day.toString().padLeft(2, '0')}'
                      : 'expiry_date_pick_hint'.tr,
                  style: TextStyle(
                    color: _expiryDate != null
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Collapsible Multi-Unit Section
            Card(
              margin: EdgeInsets.zero,
              child: ExpansionTile(
                initiallyExpanded:
                    widget.product?.hasSecondaryUnit == true ||
                    (widget.product?.unitName?.isNotEmpty == true),
                leading: Icon(
                  Icons.inventory_2_outlined,
                  color: colorScheme.primary,
                ),
                title: Text(
                  'units_section_title'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                children: [
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _unitNameController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'base_unit_name_label'.tr,
                            hintText: 'base_unit_name_hint'.tr,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _secUnitNameController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'secondary_unit_name_label'.tr,
                            hintText: 'secondary_unit_name_hint'.tr,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _secUnitFactorController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9٠-٩]'),
                            ),
                          ],
                          validator: (value) {
                            final hasName =
                                _secUnitNameController.text.trim().isNotEmpty;
                            final text = value?.trim() ?? '';
                            if (!hasName && text.isEmpty) return null;
                            final parsed = _parseInt(text);
                            if (parsed == null || parsed <= 1) {
                              return 'val_secondary_factor_invalid'.tr;
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'secondary_unit_factor_label'.tr,
                            hintText: '12',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _secUnitPriceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9٠-٩.,٫]'),
                            ),
                          ],
                          validator: (value) {
                            final hasName =
                                _secUnitNameController.text.trim().isNotEmpty;
                            final text = value?.trim() ?? '';
                            if (!hasName && text.isEmpty) return null;
                            final parsed = _parseDouble(text);
                            if (parsed == null || parsed <= 0) {
                              return 'val_price_invalid'.tr;
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'secondary_unit_price_label'.tr,
                            hintText: '0',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Obx(
              () => FilledButton(
                onPressed: widget.controller.isSubmitting.value
                    ? null
                    : _submit,
                child: widget.controller.isSubmitting.value
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Text(_isEditing ? 'save_changes'.tr : 'save'.tr),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
