import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/purchase_model.dart';

class PurchaseRepository {
  PurchaseRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<List<PurchaseModel>> getPurchases({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final response = await _dioClient.dio.get(
        ApiConfig.purchasesEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (e) => PurchaseModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<PurchaseModel?> createPurchase({
    required String supplierName,
    String? notes,
    required List<PurchaseItemModel> items,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.purchasesEndpoint,
        data: {
          'supplierName': supplierName.trim(),
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
          'items': items.map((e) => e.toCreateJson()).toList(),
        },
      );
      final data = response.data;
      if (data is Map) {
        return PurchaseModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deletePurchase(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.purchaseByIdEndpoint(id));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
