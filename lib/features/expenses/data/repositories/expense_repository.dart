import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  ExpenseRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<List<ExpenseModel>> getExpenses({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final response = await _dioClient.dio.get(
        ApiConfig.expensesEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ExpenseModel?> createExpense({
    required String title,
    String? category,
    required double amount,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.expensesEndpoint,
        data: {
          'title': title.trim(),
          'category': (category != null && category.trim().isNotEmpty)
              ? category.trim()
              : null,
          'amount': amount,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
          'expenseDate': DateTime.now().toIso8601String(),
        },
      );
      final data = response.data;
      if (data is Map) {
        return ExpenseModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteExpense(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.expenseByIdEndpoint(id));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
