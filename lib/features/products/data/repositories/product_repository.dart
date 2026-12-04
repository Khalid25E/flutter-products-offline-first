import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/product_model.dart';

class ProductRepository {
  ProductRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<List<ProductModel>> getProducts() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.productsEndpoint);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (item) => ProductModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ProductModel> getProductById(int id) async {
    try {
      final response = await _dioClient.dio.get(
        ApiConfig.productByIdEndpoint(id),
      );
      final data = response.data;
      if (data is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(data));
      }
      throw const ApiFailure(message: 'تعذّر قراءة بيانات المنتج.');
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ProductModel?> createProduct({
    required String name,
    required double price,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.productsEndpoint,
        data: {
          'name': name.trim(),
          'price': price,
        },
      );
      final data = response.data;
      if (data is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required double price,
  }) async {
    try {
      await _dioClient.dio.put(
        ApiConfig.productByIdEndpoint(id),
        data: {
          'id': id,
          'name': name.trim(),
          'price': price,
        },
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.productByIdEndpoint(id));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
