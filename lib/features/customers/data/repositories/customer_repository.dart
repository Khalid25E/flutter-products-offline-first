import 'package:get_storage/get_storage.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/customer_model.dart';

class CustomerRepository {
  CustomerRepository({
    required this._dioClient,
    bool useMemoryStore = false,
  }) : _useMemoryStore = useMemoryStore,
       _box = useMemoryStore ? null : GetStorage(boxName);

  static const String boxName = 'customers_cache_box';
  static const String _cachedCustomersKey = 'cached_customers';

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  static Future<void> clearStorageStatic() async {
    try {
      await GetStorage(boxName).erase();
    } catch (_) {
      // Box may not be initialized in headless tests.
    }
  }

  final DioClient _dioClient;
  final bool _useMemoryStore;
  final GetStorage? _box;
  List<CustomerModel> _memoryCache = <CustomerModel>[];

  List<CustomerModel> getCachedCustomers() {
    if (_useMemoryStore) {
      return List<CustomerModel>.from(_memoryCache);
    }
    try {
      final raw = _box?.read<List<dynamic>>(_cachedCustomersKey);
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCachedCustomers(List<CustomerModel> customers) async {
    if (_useMemoryStore) {
      _memoryCache = List<CustomerModel>.from(customers);
      return;
    }
    try {
      await _box?.write(
        _cachedCustomersKey,
        customers.map((c) => c.toJson()).toList(),
      );
    } catch (_) {
      // Ignore storage write errors in test environments without initialized storage.
    }
  }

  Future<void> clearCache() async {
    _memoryCache = <CustomerModel>[];
    if (_useMemoryStore) return;
    try {
      await _box?.erase();
    } catch (_) {
      // Ignore if box is not initialized.
    }
  }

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
        final list = data
            .whereType<Map>()
            .map(
              (e) => CustomerModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
        if ((search == null || search.trim().isEmpty) && !onlyWithDebt) {
          await saveCachedCustomers(list);
        }
        return list;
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
        final created = CustomerModel.fromJson(Map<String, dynamic>.from(data));
        final cached = getCachedCustomers();
        cached.removeWhere((c) => c.id == created.id);
        cached.insert(0, created);
        await saveCachedCustomers(cached);
        return created;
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
        final updated = CustomerModel.fromJson(Map<String, dynamic>.from(data));
        final cached = getCachedCustomers();
        final idx = cached.indexWhere((c) => c.id == updated.id);
        if (idx != -1) {
          cached[idx] = updated;
        } else {
          cached.insert(0, updated);
        }
        await saveCachedCustomers(cached);
        return updated;
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteCustomer(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.customerByIdEndpoint(id));
      final cached = getCachedCustomers();
      cached.removeWhere((c) => c.id == id);
      await saveCachedCustomers(cached);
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
