import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/customer_model.dart';

class CustomerRepository {
  CustomerRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<List<CustomerModel>> getCustomers({
    String? search,
    bool onlyWithDebt = false,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (onlyWithDebt) {
        queryParams['onlyWithDebt'] = true;
      }

      final response = await _dioClient.dio.get(
        ApiConfig.customersEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CustomerStatementModel> getCustomerStatement(int customerId) async {
    try {
      final response = await _dioClient.dio.get(
        ApiConfig.customerByIdEndpoint(customerId),
      );
      final data = response.data;
      if (data is Map) {
        return CustomerStatementModel.fromJson(
          Map<String, dynamic>.from(data),
        );
      }
      throw ApiFailure(message: ApiErrorHandler.handle(Object()).message);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CustomerModel?> createCustomer({
    required String name,
    String? phone,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.customersEndpoint,
        data: {
          'name': name.trim(),
          'phone': (phone != null && phone.trim().isNotEmpty)
              ? phone.trim()
              : null,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is Map) {
        return CustomerModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CustomerModel?> updateCustomer({
    required int id,
    required String name,
    String? phone,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.put(
        ApiConfig.customerByIdEndpoint(id),
        data: {
          'name': name.trim(),
          'phone': (phone != null && phone.trim().isNotEmpty)
              ? phone.trim()
              : null,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is Map) {
        return CustomerModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteCustomer(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.customerByIdEndpoint(id));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CustomerPaymentModel?> recordPayment({
    required int customerId,
    int? invoiceId,
    required double amount,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.customerPaymentsEndpoint(customerId),
        data: {
          'invoiceId': ?invoiceId,
          'amount': amount,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is Map) {
        return CustomerPaymentModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
