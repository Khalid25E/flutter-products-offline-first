import 'package:get_storage/get_storage.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/dashboard_summary_model.dart';

class DashboardRepository {
  DashboardRepository({
    required this._dioClient,
    GetStorage? cacheStorage,
  }) : _cacheStorage = cacheStorage ?? GetStorage(cacheBoxName);

  static const String cacheBoxName = 'dashboard_cache_box';
  static const String _summaryKey = 'latest_summary';

  final DioClient _dioClient;
  final GetStorage _cacheStorage;

  static Future<void> initStorage() async {
    await GetStorage.init(cacheBoxName);
  }

  DashboardSummaryModel? getCachedSummary() {
    final raw = _cacheStorage.read<dynamic>(_summaryKey);
    if (raw is Map) {
      return DashboardSummaryModel.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  Future<DashboardSummaryModel> fetchRemoteSummary() async {
    try {
      final response = await _dioClient.dio.get(
        ApiConfig.dashboardSummaryEndpoint,
      );
      final data = response.data;
      if (data is Map) {
        final summary = DashboardSummaryModel.fromJson(
          Map<String, dynamic>.from(data),
        );
        final cached = DashboardSummaryModel(
          todaySales: summary.todaySales,
          todayProfit: summary.todayProfit,
          todayExpenses: summary.todayExpenses,
          todayNetProfit: summary.todayNetProfit,
          todayInvoicesCount: summary.todayInvoicesCount,
          totalProductsCount: summary.totalProductsCount,
          lowStockCount: summary.lowStockCount,
          totalUnpaidDebts: summary.totalUnpaidDebts,
          unpaidDebtsCount: summary.unpaidDebtsCount,
          monthPurchasesTotal: summary.monthPurchasesTotal,
          monthExpensesTotal: summary.monthExpensesTotal,
          lowStockProducts: summary.lowStockProducts,
          last7DaysSales: summary.last7DaysSales,
          topSellingProducts: summary.topSellingProducts,
          cachedAt: DateTime.now(),
        );
        await _cacheStorage.write(_summaryKey, cached.toJson());
        return cached;
      }
      return DashboardSummaryModel.empty();
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> clearCache() async {
    await _cacheStorage.remove(_summaryKey);
  }
}
