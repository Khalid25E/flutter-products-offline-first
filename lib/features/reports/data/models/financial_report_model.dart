import '../../../expenses/data/models/expense_model.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../../purchases/data/models/purchase_model.dart';

enum ReportPeriodFilter {
  today,
  last7Days,
  thisMonth,
  custom,
}

class TopSellingProductSummary {
  const TopSellingProductSummary({
    required this.productName,
    required this.totalQuantity,
    required this.totalRevenue,
    required this.totalProfit,
  });

  final String productName;
  final int totalQuantity;
  final double totalRevenue;
  final double totalProfit;
}

class ExpenseCategorySummary {
  const ExpenseCategorySummary({
    required this.label,
    required this.count,
    required this.totalAmount,
  });

  final String label;
  final int count;
  final double totalAmount;
}

class FinancialReportModel {
  const FinancialReportModel({
    required this.from,
    required this.to,
    required this.totalSales,
    required this.cashSales,
    required this.creditSales,
    required this.invoicesCount,
    required this.totalSalesProfit,
    required this.totalExpenses,
    required this.realNetProfit,
    required this.totalPurchases,
    required this.purchasesCount,
    required this.totalUnpaidDebts,
    required this.unpaidDebtsCount,
    required this.topSellingProducts,
    required this.expenseSummaries,
    required this.expensesCount,
  });

  final DateTime from;
  final DateTime to;
  final double totalSales;
  final double cashSales;
  final double creditSales;
  final int invoicesCount;
  final double totalSalesProfit;
  final double totalExpenses;
  final double realNetProfit;
  final double totalPurchases;
  final int purchasesCount;
  final double totalUnpaidDebts;
  final int unpaidDebtsCount;
  final List<TopSellingProductSummary> topSellingProducts;
  final List<ExpenseCategorySummary> expenseSummaries;
  final int expensesCount;

  bool get isEmpty =>
      invoicesCount == 0 && purchasesCount == 0 && expensesCount == 0;

  factory FinancialReportModel.compute({
    required DateTime from,
    required DateTime to,
    required List<InvoiceModel> invoices,
    required List<PurchaseModel> purchases,
    required List<ExpenseModel> expenses,
    String fallbackExpenseLabel = 'عام',
    int maxTopProducts = 8,
  }) {
    var totalSales = 0.0;
    var cashSales = 0.0;
    var creditSales = 0.0;
    var totalSalesProfit = 0.0;
    var totalUnpaidDebts = 0.0;
    var unpaidDebtsCount = 0;

    final productAgg = <String, _MutableProductAgg>{};

    for (final invoice in invoices) {
      totalSales += invoice.total;
      if (invoice.isCredit) {
        creditSales += invoice.total;
      } else {
        cashSales += invoice.total;
      }

      if (!invoice.isPaid) {
        totalUnpaidDebts += invoice.total;
        unpaidDebtsCount += 1;
      }

      final invoiceProfit =
          invoice.totalProfit ??
          (invoice.total -
              invoice.items.fold<double>(
                0.0,
                (sum, item) => sum + ((item.unitCostPrice ?? 0.0) * item.quantity),
              ));
      totalSalesProfit += invoiceProfit;

      for (final item in invoice.items) {
        final normalizedName = item.productName.trim();
        final key = item.productId != null
            ? 'id_${item.productId}'
            : 'name_${normalizedName.toLowerCase()}';
        final existing = productAgg[key];
        final itemProfit = item.unitCostPrice != null
            ? (item.unitPrice - item.unitCostPrice!) * item.quantity
            : 0.0;
        if (existing == null) {
          productAgg[key] = _MutableProductAgg(
            name: normalizedName.isEmpty ? '-' : normalizedName,
            quantity: item.quantity,
            revenue: item.lineTotal,
            profit: itemProfit,
          );
        } else {
          existing.quantity += item.quantity;
          existing.revenue += item.lineTotal;
          existing.profit += itemProfit;
        }
      }
    }

    final topProductsList =
        productAgg.values
            .map(
              (agg) => TopSellingProductSummary(
                productName: agg.name,
                totalQuantity: agg.quantity,
                totalRevenue: agg.revenue,
                totalProfit: agg.profit,
              ),
            )
            .toList()
          ..sort((a, b) {
            final qtyCompare = b.totalQuantity.compareTo(a.totalQuantity);
            if (qtyCompare != 0) return qtyCompare;
            return b.totalRevenue.compareTo(a.totalRevenue);
          });

    final totalPurchases = purchases.fold<double>(
      0.0,
      (sum, item) => sum + item.totalAmount,
    );

    var totalExpenses = 0.0;
    final expenseAgg = <String, _MutableExpenseAgg>{};
    for (final expense in expenses) {
      totalExpenses += expense.amount;
      final category = expense.category?.trim();
      final title = expense.title.trim();
      final label = (category != null && category.isNotEmpty)
          ? category
          : (title.isNotEmpty ? title : fallbackExpenseLabel);
      final key = label.toLowerCase();
      final existing = expenseAgg[key];
      if (existing == null) {
        expenseAgg[key] = _MutableExpenseAgg(
          label: label,
          count: 1,
          amount: expense.amount,
        );
      } else {
        existing.count += 1;
        existing.amount += expense.amount;
      }
    }

    final expenseSummaries =
        expenseAgg.values
            .map(
              (agg) => ExpenseCategorySummary(
                label: agg.label,
                count: agg.count,
                totalAmount: agg.amount,
              ),
            )
            .toList()
          ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

    return FinancialReportModel(
      from: from,
      to: to,
      totalSales: totalSales,
      cashSales: cashSales,
      creditSales: creditSales,
      invoicesCount: invoices.length,
      totalSalesProfit: totalSalesProfit,
      totalExpenses: totalExpenses,
      realNetProfit: totalSalesProfit - totalExpenses,
      totalPurchases: totalPurchases,
      purchasesCount: purchases.length,
      totalUnpaidDebts: totalUnpaidDebts,
      unpaidDebtsCount: unpaidDebtsCount,
      topSellingProducts: topProductsList.take(maxTopProducts).toList(),
      expenseSummaries: expenseSummaries,
      expensesCount: expenses.length,
    );
  }
}

class _MutableProductAgg {
  _MutableProductAgg({
    required this.name,
    required this.quantity,
    required this.revenue,
    required this.profit,
  });

  final String name;
  int quantity;
  double revenue;
  double profit;
}

class _MutableExpenseAgg {
  _MutableExpenseAgg({
    required this.label,
    required this.count,
    required this.amount,
  });

  final String label;
  int count;
  double amount;
}
