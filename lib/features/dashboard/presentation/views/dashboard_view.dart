import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../products/presentation/controllers/product_controller.dart';
import '../../data/models/dashboard_summary_model.dart';
import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  String _fmtAmount(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String _currentMonthLabel() {
    final now = DateTime.now();
    const arabicMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    const englishMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final isArabic = Get.locale?.languageCode != 'en';
    final monthName = isArabic
        ? arabicMonths[now.month - 1]
        : englishMonths[now.month - 1];
    return '$monthName ${now.year}';
  }

  String _shortDayLabel(String rawDate) {
    final parsed = DateTime.tryParse(rawDate);
    if (parsed != null) {
      return '${parsed.day}/${parsed.month}';
    }
    if (rawDate.length > 5) {
      return rawDate.substring(rawDate.length - 5);
    }
    return rawDate;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasNotif = Get.isRegistered<NotificationService>();
    final notifService = hasNotif ? Get.find<NotificationService>() : null;
    final hasProducts = Get.isRegistered<ProductController>();
    final productController = hasProducts
        ? Get.find<ProductController>()
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(controller.storeName),
            Text(
              controller.displayRole,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: TextButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.reports),
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.assessment_outlined, size: 18),
              label: Text(
                'reports_shortcut_label'.tr,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (notifService != null)
            Obx(() {
              final unread = notifService.unreadCount;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: IconButton(
                  tooltip: 'notifications_title'.tr,
                  onPressed: () => Get.toNamed(AppRoutes.notifications),
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ),
              );
            }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value &&
            controller.summary.value.cachedAt == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.isNotEmpty &&
            controller.summary.value.cachedAt == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.onSurface),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 180,
                    child: FilledButton.icon(
                      onPressed: controller.fetchSummary,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text('retry'.tr),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final data = controller.summary.value;
        final currency = controller.currency;

        return RefreshIndicator(
          onRefresh: () async {
            await controller.fetchSummary(showLoader: false);
            if (productController != null) {
              await productController.sync();
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (controller.isShowingCached.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'showing_cached_summary'.tr,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Sync Status Bar
              if (productController != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _DashboardSyncBar(
                    productController: productController,
                    onAfterSync: () =>
                        controller.fetchSummary(showLoader: false),
                  ),
                ),

              // KPI Grid (2 columns)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.32,
                children: [
                  _KpiCard(
                    title: 'today_sales'.tr,
                    value: '${_fmtAmount(data.todaySales)} $currency',
                    subtitle: 'today_invoices_count'.trParams({
                      'count': '${data.todayInvoicesCount}',
                    }),
                    icon: Icons.trending_up_rounded,
                    accentColor: colorScheme.primary,
                  ),
                  _KpiCard(
                    title: 'today_net_profit'.tr,
                    value: '${_fmtAmount(data.todayNetProfit)} $currency',
                    subtitle: 'after_expenses_hint'.tr,
                    icon: Icons.account_balance_wallet_outlined,
                    accentColor: AppTheme.successColor,
                  ),
                  _KpiCard(
                    title: 'unpaid_debts'.tr,
                    value: '${_fmtAmount(data.totalUnpaidDebts)} $currency',
                    subtitle: 'unpaid_debts_count'.trParams({
                      'count': '${data.unpaidDebtsCount}',
                    }),
                    icon: Icons.request_quote_outlined,
                    accentColor: AppTheme.errorColor,
                  ),
                  _KpiCard(
                    title: 'today_expenses'.tr,
                    value: '${_fmtAmount(data.todayExpenses)} $currency',
                    icon: Icons.money_off_csred_rounded,
                    accentColor: const Color(0xFF8B5CF6),
                  ),
                  _KpiCard(
                    title: 'month_purchases'.tr,
                    value: '${_fmtAmount(data.monthPurchasesTotal)} $currency',
                    subtitle: _currentMonthLabel(),
                    icon: Icons.local_shipping_outlined,
                    accentColor: colorScheme.secondary,
                  ),
                  _KpiCard(
                    title: 'low_stock_items'.tr,
                    value: '${data.lowStockCount}',
                    subtitle: 'low_stock_tap_hint'.tr,
                    icon: Icons.warning_amber_rounded,
                    accentColor: AppTheme.warningColor,
                    onTap: () => _showLowStockSheet(context, data),
                  ),
                  _KpiCard(
                    title: 'expiring_soon_title'.tr,
                    value: '${data.expiringSoonCount}',
                    subtitle: 'low_stock_tap_hint'.tr,
                    icon: Icons.event_busy_outlined,
                    accentColor: AppTheme.errorColor,
                    onTap: () => _showExpiringSoonSheet(context, data),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Last 7 Days Sales Chart
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'last_7_days_sales'.tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (data.last7DaysSales.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              'no_sales_chart_data'.tr,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          height: 200,
                          child: _Last7DaysBarChart(
                            items: data.last7DaysSales,
                            currency: currency,
                            labelBuilder: _shortDayLabel,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Top Selling Products
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.star_outline_rounded,
                            color: AppTheme.warningColor,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'top_selling_products'.tr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (data.topSellingProducts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'no_top_products_yet'.tr,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: data.topSellingProducts.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = data.topSellingProducts[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                              title: Text(
                                item.productName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'sold_units'.trParams({
                                  'count': '${item.totalQuantity}',
                                }),
                              ),
                              trailing: Text(
                                '${_fmtAmount(item.totalRevenue)} $currency',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.primary,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Future<void> _showLowStockSheet(
    BuildContext context,
    DashboardSummaryModel data,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final hasProducts = Get.isRegistered<ProductController>();
    final localLowStock = hasProducts
        ? Get.find<ProductController>().products
              .where((p) => p.isLowStock)
              .map(
                (p) => LowStockProductItem(
                  id: p.id,
                  name: p.name,
                  stockQuantity: p.stockQuantity,
                  minStockAlert: p.minStockAlert,
                  barcode: p.barcode,
                ),
              )
              .toList()
        : const <LowStockProductItem>[];

    final items = data.lowStockProducts.isNotEmpty
        ? data.lowStockProducts
        : localLowStock;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomPadding =
            MediaQuery.viewInsetsOf(sheetContext).bottom +
            MediaQuery.paddingOf(sheetContext).bottom +
            16;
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.warningColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'low_stock_sheet_title'.tr,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'no_low_stock_items'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.warningColor.withValues(
                                alpha: 0.14,
                              ),
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                color: AppTheme.warningColor,
                              ),
                            ),
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${'min_alert_prefix'.tr} ${item.minStockAlert}',
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.warningColor.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${'quantity_prefix'.tr} ${item.stockQuantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.warningColor,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showExpiringSoonSheet(
    BuildContext context,
    DashboardSummaryModel data,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final hasProducts = Get.isRegistered<ProductController>();
    final localExpiring = hasProducts
        ? Get.find<ProductController>().products
              .where((p) => p.isExpired || p.isExpiringSoon)
              .map(
                (p) => ExpiringSoonProductItem(
                  id: p.id,
                  name: p.name,
                  stockQuantity: p.stockQuantity,
                  expiryDate: p.expiryDate!,
                  isExpired: p.isExpired,
                  daysUntilExpiry: p.daysUntilExpiry ?? 0,
                  barcode: p.barcode,
                ),
              )
              .toList()
        : const <ExpiringSoonProductItem>[];

    final items = data.expiringSoonProducts.isNotEmpty
        ? data.expiringSoonProducts
        : localExpiring;

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomPadding =
            MediaQuery.viewInsetsOf(sheetContext).bottom +
            MediaQuery.paddingOf(sheetContext).bottom +
            16;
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.event_busy_outlined,
                      color: AppTheme.errorColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'expiring_soon_sheet_title'.tr,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'no_expiring_soon_items'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final expDateText =
                            '${item.expiryDate.year}/${item.expiryDate.month.toString().padLeft(2, '0')}/${item.expiryDate.day.toString().padLeft(2, '0')}';
                        final accent = item.isExpired
                            ? AppTheme.errorColor
                            : AppTheme.warningColor;
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: accent.withValues(alpha: 0.14),
                              child: Icon(
                                item.isExpired
                                    ? Icons.event_busy_rounded
                                    : Icons.schedule_rounded,
                                color: accent,
                              ),
                            ),
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '$expDateText • ${'quantity_prefix'.tr} ${item.stockQuantity}',
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.isExpired
                                    ? 'product_expired_badge'.tr
                                    : 'product_expiring_days_badge'.trParams({
                                        'days': '${item.daysUntilExpiry}',
                                      }),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DashboardSyncBar extends StatelessWidget {
  const _DashboardSyncBar({
    required this.productController,
    required this.onAfterSync,
  });

  final ProductController productController;
  final Future<void> Function() onAfterSync;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(
      () => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _MiniStatusDot(
                    color: AppTheme.successColor,
                    label:
                        '${'stat_synced'.tr}: ${productController.syncedCount}',
                  ),
                  _MiniStatusDot(
                    color: AppTheme.warningColor,
                    label:
                        '${'stat_pending'.tr}: ${productController.pendingCount.value}',
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: productController.isSyncing.value
                    ? null
                    : () async {
                        await productController.sync(showFeedback: true);
                        await onAfterSync();
                      },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: productController.isSyncing.value
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 17),
                label: Text(
                  productController.isSyncing.value
                      ? 'syncing_label'.tr
                      : 'sync_button'.tr,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatusDot extends StatelessWidget {
  const _MiniStatusDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: accentColor, size: 19),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: accentColor,
                  ),
                )
              else
                const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

class _Last7DaysBarChart extends StatelessWidget {
  const _Last7DaysBarChart({
    required this.items,
    required this.currency,
    required this.labelBuilder,
  });

  final List<DailySalesItem> items;
  final String currency;
  final String Function(String) labelBuilder;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxY = items
        .map((e) => e.sales)
        .fold<double>(0.0, (prev, val) => val > prev ? val : prev);
    final effectiveMaxY = maxY <= 0 ? 100.0 : (maxY * 1.25);

    return BarChart(
      BarChartData(
        maxY: effectiveMaxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = items[group.x.toInt()];
              return BarTooltipItem(
                '${labelBuilder(day.date)}\n${rod.toY.toStringAsFixed(0)} $currency',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: TextStyle(
                  fontSize: 10.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= items.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labelBuilder(items[idx].date),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(items.length, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: items[index].sales,
                color: colorScheme.primary,
                width: 16,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
