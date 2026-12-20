import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/financial_report_model.dart';
import '../controllers/report_controller.dart';

class ReportsView extends GetView<ReportController> {
  const ReportsView({super.key});

  String _fmt(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String _fmtDateShort(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  Future<void> _pickCustomDateRange(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = controller.customDateRange.value;
    final initialRange =
        existing ??
        DateTimeRange(
          start: DateTime(today.year, today.month, 1),
          end: today,
        );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: today,
      initialDateRange: initialRange.end.isAfter(today)
          ? DateTimeRange(start: initialRange.start, end: today)
          : initialRange,
      helpText: 'select_date_range_help'.tr,
      saveText: 'ok'.tr,
      cancelText: 'cancel'.tr,
    );

    if (picked != null) {
      await controller.applyCustomDateRange(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (!controller.isOwner) {
      return Scaffold(
        appBar: AppBar(title: Text('financial_reports_title'.tr)),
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
        title: Text('financial_reports_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'retry'.tr,
              onPressed: controller.isLoading.value
                  ? null
                  : () => controller.loadReport(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Period Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Obx(() {
              final selected = controller.selectedPeriod.value;
              final customRange = controller.customDateRange.value;
              final customLabel =
                  selected == ReportPeriodFilter.custom && customRange != null
                  ? '${_fmtDateShort(customRange.start)} - ${_fmtDateShort(customRange.end)}'
                  : 'custom_date_range'.tr;

              return Row(
                children: [
                  ChoiceChip(
                    label: Text('date_today'.tr),
                    selected: selected == ReportPeriodFilter.today,
                    onSelected: (_) =>
                        controller.selectPeriod(ReportPeriodFilter.today),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('date_last7'.tr),
                    selected: selected == ReportPeriodFilter.last7Days,
                    onSelected: (_) =>
                        controller.selectPeriod(ReportPeriodFilter.last7Days),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('report_this_month'.tr),
                    selected: selected == ReportPeriodFilter.thisMonth,
                    onSelected: (_) =>
                        controller.selectPeriod(ReportPeriodFilter.thisMonth),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    avatar: const Icon(Icons.date_range_rounded, size: 17),
                    label: Text(customLabel),
                    selected: selected == ReportPeriodFilter.custom,
                    onSelected: (_) => _pickCustomDateRange(context),
                  ),
                ],
              );
            }),
          ),

          // Main Report Content
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value &&
                  controller.report.value == null) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.errorMessage.isNotEmpty &&
                  controller.report.value == null) {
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
                          style: TextStyle(
                            fontSize: 15,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 180,
                          child: FilledButton.icon(
                            onPressed: () => controller.loadReport(),
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text('retry'.tr),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final data = controller.report.value;
              if (data == null) {
                return const SizedBox.shrink();
              }

              final currency = controller.currency;
              final isPositiveProfit = data.realNetProfit >= 0;

              return RefreshIndicator(
                onRefresh: () => controller.loadReport(showLoader: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  children: [
                    if (controller.isOfflineNotice.value)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.warningColor.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.warningColor.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                color: AppTheme.warningColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'report_offline_notice'.tr,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (controller.isLoading.value)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: LinearProgressIndicator(),
                      ),

                    if (data.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 32,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.assessment_outlined,
                                size: 54,
                                color: colorScheme.primary.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'report_empty_title'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'report_empty_subtitle'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      // Real Net Profit Hero Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isPositiveProfit
                                ? [
                                    const Color(0xFF047857),
                                    const Color(0xFF10B981),
                                  ]
                                : [
                                    const Color(0xFFB91C1C),
                                    const Color(0xFFEF4444),
                                  ],
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    isPositiveProfit
                                        ? Icons.account_balance_wallet_rounded
                                        : Icons.trending_down_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'report_real_net_profit'.tr,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    controller.activePeriodLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '${_fmt(data.realNetProfit)} $currency',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'report_net_profit_formula'.trParams({
                                'profit':
                                    '${_fmt(data.totalSalesProfit)} $currency',
                                'expenses':
                                    '${_fmt(data.totalExpenses)} $currency',
                              }),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Sales Breakdown Card (Total + Cash + Credit + Count)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primary.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.point_of_sale_rounded,
                                      color: colorScheme.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'report_total_sales'.tr,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'report_invoices_count_short'.trParams({
                                        'count': '${data.invoicesCount}',
                                      }),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${_fmt(data.totalSales)} $currency',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _BreakdownTile(
                                      label: 'report_cash_sales'.tr,
                                      value:
                                          '${_fmt(data.cashSales)} $currency',
                                      color: AppTheme.successColor,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _BreakdownTile(
                                      label: 'report_credit_sales'.tr,
                                      value:
                                          '${_fmt(data.creditSales)} $currency',
                                      color: AppTheme.warningColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 2x2 Metrics Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.38,
                        children: [
                          _ReportMetricCard(
                            title: 'report_sales_profit'.tr,
                            value: '${_fmt(data.totalSalesProfit)} $currency',
                            icon: Icons.trending_up_rounded,
                            accentColor: AppTheme.successColor,
                          ),
                          _ReportMetricCard(
                            title: 'report_operating_expenses'.tr,
                            value: '${_fmt(data.totalExpenses)} $currency',
                            subtitle: 'report_records_count'.trParams({
                              'count': '${data.expensesCount}',
                            }),
                            icon: Icons.money_off_csred_rounded,
                            accentColor: const Color(0xFF8B5CF6),
                          ),
                          _ReportMetricCard(
                            title: 'report_period_purchases'.tr,
                            value: '${_fmt(data.totalPurchases)} $currency',
                            subtitle: 'report_records_count'.trParams({
                              'count': '${data.purchasesCount}',
                            }),
                            icon: Icons.local_shipping_outlined,
                            accentColor: colorScheme.secondary,
                          ),
                          _ReportMetricCard(
                            title: 'report_unpaid_debts'.tr,
                            value: '${_fmt(data.totalUnpaidDebts)} $currency',
                            subtitle: 'unpaid_debts_count'.trParams({
                              'count': '${data.unpaidDebtsCount}',
                            }),
                            icon: Icons.request_quote_outlined,
                            accentColor: AppTheme.errorColor,
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Top Selling Products Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_outline_rounded,
                                    color: AppTheme.warningColor,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'report_top_products_section'.tr,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (data.topSellingProducts.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'report_no_top_products'.tr,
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
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final item = data.topSellingProducts[index];
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: CircleAvatar(
                                        backgroundColor: colorScheme.primary
                                            .withValues(alpha: 0.12),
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
                                        '${_fmt(item.totalRevenue)} $currency',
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

                      const SizedBox(height: 14),

                      // Expenses Summary Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.receipt_outlined,
                                    color: Color(0xFF8B5CF6),
                                    size: 21,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'report_expenses_summary_section'.tr,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (data.expenseSummaries.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  child: Center(
                                    child: Text(
                                      'report_no_expenses'.tr,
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
                                  itemCount: data.expenseSummaries.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final item = data.expenseSummaries[index];
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        item.label,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'report_records_count'.trParams({
                                          'count': '${item.count}',
                                        }),
                                      ),
                                      trailing: Text(
                                        '${_fmt(item.totalAmount)} $currency',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF8B5CF6),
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
                  ],
                ),
              );
            }),
          ),

          // Sticky Export & Share Bottom Bar (PDF + Excel)
          Obx(() {
            final hasReport = controller.report.value != null;
            final exportingPdf = controller.isExportingPdf.value;
            final exportingExcel = controller.isExportingExcel.value;
            return Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: (!hasReport || exportingPdf)
                              ? null
                              : controller.exportAndSharePdf,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 50),
                          ),
                          icon: exportingPdf
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.picture_as_pdf_rounded),
                          label: Text('export_report_pdf'.tr),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: (!hasReport || exportingExcel)
                              ? null
                              : controller.exportAndShareExcel,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.successColor.withValues(
                              alpha: 0.14,
                            ),
                            foregroundColor: AppTheme.successColor,
                            minimumSize: const Size(0, 50),
                          ),
                          icon: exportingExcel
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.successColor,
                                  ),
                                )
                              : const Icon(Icons.table_view_rounded),
                          label: Text('export_report_excel'.tr),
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
}

class _BreakdownTile extends StatelessWidget {
  const _BreakdownTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMetricCard extends StatelessWidget {
  const _ReportMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.subtitle,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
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
                fontSize: 16.5,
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
    );
  }
}
