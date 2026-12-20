class LowStockProductItem {
  const LowStockProductItem({
    required this.id,
    required this.name,
    required this.stockQuantity,
    required this.minStockAlert,
    this.barcode,
  });

  final int id;
  final String name;
  final int stockQuantity;
  final int minStockAlert;
  final String? barcode;

  factory LowStockProductItem.fromJson(Map<String, dynamic> json) {
    return LowStockProductItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      minStockAlert: (json['minStockAlert'] as num?)?.toInt() ?? 5,
      barcode: json['barcode']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'stockQuantity': stockQuantity,
    'minStockAlert': minStockAlert,
    'barcode': barcode,
  };
}

class ExpiringSoonProductItem {
  const ExpiringSoonProductItem({
    required this.id,
    required this.name,
    required this.stockQuantity,
    required this.expiryDate,
    required this.isExpired,
    required this.daysUntilExpiry,
    this.barcode,
  });

  final int id;
  final String name;
  final int stockQuantity;
  final DateTime expiryDate;
  final bool isExpired;
  final int daysUntilExpiry;
  final String? barcode;

  factory ExpiringSoonProductItem.fromJson(Map<String, dynamic> json) {
    final expiry =
        DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
        DateTime.now();
    final days = (json['daysUntilExpiry'] as num?)?.toInt() ?? 0;
    return ExpiringSoonProductItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      expiryDate: expiry,
      isExpired: json['isExpired'] == true || days < 0,
      daysUntilExpiry: days,
      barcode: json['barcode']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'stockQuantity': stockQuantity,
    'expiryDate': expiryDate.toIso8601String(),
    'isExpired': isExpired,
    'daysUntilExpiry': daysUntilExpiry,
    'barcode': barcode,
  };
}

class DailySalesItem {
  const DailySalesItem({
    required this.date,
    required this.sales,
    required this.profit,
    required this.invoicesCount,
  });

  final String date;
  final double sales;
  final double profit;
  final int invoicesCount;

  factory DailySalesItem.fromJson(Map<String, dynamic> json) {
    return DailySalesItem(
      date: json['date']?.toString() ?? '',
      sales: (json['sales'] as num?)?.toDouble() ?? 0.0,
      profit: (json['profit'] as num?)?.toDouble() ?? 0.0,
      invoicesCount: (json['invoicesCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'sales': sales,
    'profit': profit,
    'invoicesCount': invoicesCount,
  };
}

class TopSellingProductItem {
  const TopSellingProductItem({
    this.productId,
    required this.productName,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  final int? productId;
  final String productName;
  final int totalQuantity;
  final double totalRevenue;

  factory TopSellingProductItem.fromJson(Map<String, dynamic> json) {
    return TopSellingProductItem(
      productId: (json['productId'] as num?)?.toInt(),
      productName: json['productName']?.toString() ?? '',
      totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'productName': productName,
    'totalQuantity': totalQuantity,
    'totalRevenue': totalRevenue,
  };
}

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.todaySales,
    required this.todayProfit,
    required this.todayExpenses,
    required this.todayNetProfit,
    required this.todayInvoicesCount,
    required this.totalProductsCount,
    required this.lowStockCount,
    this.expiringSoonCount = 0,
    required this.totalUnpaidDebts,
    required this.unpaidDebtsCount,
    required this.monthPurchasesTotal,
    required this.monthExpensesTotal,
    required this.lowStockProducts,
    this.expiringSoonProducts = const [],
    required this.last7DaysSales,
    required this.topSellingProducts,
    this.cachedAt,
  });

  final double todaySales;
  final double todayProfit;
  final double todayExpenses;
  final double todayNetProfit;
  final int todayInvoicesCount;
  final int totalProductsCount;
  final int lowStockCount;
  final int expiringSoonCount;
  final double totalUnpaidDebts;
  final int unpaidDebtsCount;
  final double monthPurchasesTotal;
  final double monthExpensesTotal;
  final List<LowStockProductItem> lowStockProducts;
  final List<ExpiringSoonProductItem> expiringSoonProducts;
  final List<DailySalesItem> last7DaysSales;
  final List<TopSellingProductItem> topSellingProducts;
  final DateTime? cachedAt;

  factory DashboardSummaryModel.empty() {
    return const DashboardSummaryModel(
      todaySales: 0,
      todayProfit: 0,
      todayExpenses: 0,
      todayNetProfit: 0,
      todayInvoicesCount: 0,
      totalProductsCount: 0,
      lowStockCount: 0,
      expiringSoonCount: 0,
      totalUnpaidDebts: 0,
      unpaidDebtsCount: 0,
      monthPurchasesTotal: 0,
      monthExpensesTotal: 0,
      lowStockProducts: [],
      expiringSoonProducts: [],
      last7DaysSales: [],
      topSellingProducts: [],
    );
  }

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final lowStockRaw = json['lowStockProducts'];
    final expiringRaw = json['expiringSoonProducts'];
    final last7Raw = json['last7DaysSales'];
    final topRaw = json['topSellingProducts'];

    return DashboardSummaryModel(
      todaySales: (json['todaySales'] as num?)?.toDouble() ?? 0.0,
      todayProfit: (json['todayProfit'] as num?)?.toDouble() ?? 0.0,
      todayExpenses: (json['todayExpenses'] as num?)?.toDouble() ?? 0.0,
      todayNetProfit: (json['todayNetProfit'] as num?)?.toDouble() ?? 0.0,
      todayInvoicesCount: (json['todayInvoicesCount'] as num?)?.toInt() ?? 0,
      totalProductsCount: (json['totalProductsCount'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      expiringSoonCount: (json['expiringSoonCount'] as num?)?.toInt() ?? 0,
      totalUnpaidDebts: (json['totalUnpaidDebts'] as num?)?.toDouble() ?? 0.0,
      unpaidDebtsCount: (json['unpaidDebtsCount'] as num?)?.toInt() ?? 0,
      monthPurchasesTotal:
          (json['monthPurchasesTotal'] as num?)?.toDouble() ?? 0.0,
      monthExpensesTotal:
          (json['monthExpensesTotal'] as num?)?.toDouble() ?? 0.0,
      lowStockProducts: lowStockRaw is List
          ? lowStockRaw
                .whereType<Map>()
                .map(
                  (e) => LowStockProductItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      expiringSoonProducts: expiringRaw is List
          ? expiringRaw
                .whereType<Map>()
                .map(
                  (e) => ExpiringSoonProductItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      last7DaysSales: last7Raw is List
          ? last7Raw
                .whereType<Map>()
                .map(
                  (e) => DailySalesItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      topSellingProducts: topRaw is List
          ? topRaw
                .whereType<Map>()
                .map(
                  (e) => TopSellingProductItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      cachedAt: DateTime.tryParse(json['cachedAt']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
    'todaySales': todaySales,
    'todayProfit': todayProfit,
    'todayExpenses': todayExpenses,
    'todayNetProfit': todayNetProfit,
    'todayInvoicesCount': todayInvoicesCount,
    'totalProductsCount': totalProductsCount,
    'lowStockCount': lowStockCount,
    'expiringSoonCount': expiringSoonCount,
    'totalUnpaidDebts': totalUnpaidDebts,
    'unpaidDebtsCount': unpaidDebtsCount,
    'monthPurchasesTotal': monthPurchasesTotal,
    'monthExpensesTotal': monthExpensesTotal,
    'lowStockProducts': lowStockProducts.map((e) => e.toJson()).toList(),
    'expiringSoonProducts': expiringSoonProducts
        .map((e) => e.toJson())
        .toList(),
    'last7DaysSales': last7DaysSales.map((e) => e.toJson()).toList(),
    'topSellingProducts': topSellingProducts.map((e) => e.toJson()).toList(),
    'cachedAt': (cachedAt ?? DateTime.now()).toIso8601String(),
  };
}
