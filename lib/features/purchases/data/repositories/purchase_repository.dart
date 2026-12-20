import 'package:get_storage/get_storage.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../products/data/datasources/product_local_source.dart';
import '../../../products/data/models/product_model.dart';
import '../models/purchase_model.dart';

class PurchaseMutationResult {
  const PurchaseMutationResult({
    required this.syncedWithServer,
    this.purchase,
  });

  final bool syncedWithServer;
  final PurchaseModel? purchase;
}

class PurchaseRepository {
  PurchaseRepository({
    required this._dioClient,
    GetStorage? storage,
    bool useMemoryStore = false,
  }) : _useMemoryStore = useMemoryStore,
       _storage = useMemoryStore ? null : (storage ?? GetStorage(boxName));

  static const String boxName = 'purchases_cache_box';
  static const String _cachedKey = 'cached_purchases';
  static const String _pendingKey = 'pending_purchases';

  final DioClient _dioClient;
  final bool _useMemoryStore;
  final GetStorage? _storage;
  final List<Map<String, dynamic>> _memCached = [];
  final List<Map<String, dynamic>> _memPending = [];

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  bool _isConnectivityOrServerError(ApiFailure failure) {
    final code = failure.statusCode;
    return code == null || code >= 500;
  }

  List<PurchaseModel> _readList(String key, List<Map<String, dynamic>> mem) {
    final raw = _useMemoryStore ? mem : _storage?.read<dynamic>(key);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => PurchaseModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<void> _writeList(
    String key,
    List<PurchaseModel> items,
    List<Map<String, dynamic>> mem,
  ) async {
    final encoded = items.map((e) => e.toJson()).toList();
    if (_useMemoryStore) {
      mem
        ..clear()
        ..addAll(encoded);
    } else {
      await _storage?.write(key, encoded);
    }
  }

  List<PurchaseModel> getPendingLocalPurchases() =>
      _readList(_pendingKey, _memPending);

  List<PurchaseModel> getLocalPurchases({DateTime? from, DateTime? to}) {
    final pending = _readList(_pendingKey, _memPending);
    final cached = _readList(_cachedKey, _memCached);
    final combined = <PurchaseModel>[...pending, ...cached];
    final filtered = combined.where((p) {
      if (from != null && p.createdAt.isBefore(from)) return false;
      if (to != null && p.createdAt.isAfter(to)) return false;
      return true;
    }).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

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
      final remote = data is List
          ? data
                .whereType<Map>()
                .map(
                  (e) => PurchaseModel.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : <PurchaseModel>[];

      if (from == null && to == null) {
        await _writeList(_cachedKey, remote, _memCached);
      }

      final pending = _readList(_pendingKey, _memPending).where((p) {
        if (from != null && p.createdAt.isBefore(from)) return false;
        if (to != null && p.createdAt.isAfter(to)) return false;
        return true;
      }).toList();

      final combined = <PurchaseModel>[...pending, ...remote];
      combined.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return combined;
    } catch (error) {
      final failure = ApiErrorHandler.handle(error);
      if (_isConnectivityOrServerError(failure)) {
        return getLocalPurchases(from: from, to: to);
      }
      throw failure;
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

  Future<void> _increaseLocalProductStock(
    ProductLocalSource? productLocalSource,
    List<PurchaseItemModel> items,
  ) async {
    if (productLocalSource == null) return;
    for (final item in items) {
      final pid = item.productId;
      if (pid == null) continue;
      final localId = ProductModel.serverLocalId(pid);
      final existing = await productLocalSource.getByLocalId(localId);
      if (existing != null) {
        await productLocalSource.upsertProduct(
          existing.copyWith(
            stockQuantity: existing.stockQuantity + item.quantity,
            updatedAt: DateTime.now(),
          ),
        );
      }
    }
  }

  Future<PurchaseMutationResult> createPurchaseOfflineAware({
    required String supplierName,
    String? notes,
    required List<PurchaseItemModel> items,
    required bool isOnline,
    ProductLocalSource? productLocalSource,
  }) async {
    if (isOnline) {
      try {
        final remote = await createPurchase(
          supplierName: supplierName,
          notes: notes,
          items: items,
        );
        if (remote != null) {
          final cached = _readList(_cachedKey, _memCached);
          cached.insert(0, remote);
          await _writeList(_cachedKey, cached, _memCached);
        }
        return PurchaseMutationResult(
          syncedWithServer: true,
          purchase: remote,
        );
      } on ApiFailure catch (failure) {
        if (!_isConnectivityOrServerError(failure)) rethrow;
      }
    }

    final offlinePurchase = PurchaseModel.createOffline(
      supplierName: supplierName,
      notes: notes,
      items: items,
    );
    final pending = _readList(_pendingKey, _memPending);
    pending.insert(0, offlinePurchase);
    await _writeList(_pendingKey, pending, _memPending);

    await _increaseLocalProductStock(productLocalSource, items);

    return PurchaseMutationResult(
      syncedWithServer: false,
      purchase: offlinePurchase,
    );
  }

  Future<int> syncPendingPurchases() async {
    final pending = _readList(_pendingKey, _memPending);
    if (pending.isEmpty) return 0;

    final remaining = <PurchaseModel>[];
    var pushed = 0;

    for (final item in pending) {
      try {
        await createPurchase(
          supplierName: item.supplierName,
          notes: item.notes,
          items: item.items,
        );
        pushed += 1;
      } on ApiFailure catch (failure) {
        if (failure.statusCode == 401) rethrow;
        if (_isConnectivityOrServerError(failure)) {
          remaining.add(item);
        }
        // Client 4xx errors drop malformed pending item to prevent infinite loops.
      }
    }

    await _writeList(_pendingKey, remaining, _memPending);
    if (pushed > 0) {
      try {
        await getPurchases();
      } catch (_) {
        // Ignore follow-up cache refresh errors.
      }
    }
    return pushed;
  }

  Future<void> deletePurchase(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.purchaseByIdEndpoint(id));
      final cached = _readList(_cachedKey, _memCached)
        ..removeWhere((p) => p.id == id);
      await _writeList(_cachedKey, cached, _memCached);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deletePurchaseOfflineAware(PurchaseModel purchase) async {
    if (purchase.isPendingSync) {
      final pending = _readList(_pendingKey, _memPending)
        ..removeWhere(
          (p) =>
              (purchase.localId != null && p.localId == purchase.localId) ||
              p.id == purchase.id,
        );
      await _writeList(_pendingKey, pending, _memPending);
      return;
    }
    await deletePurchase(purchase.id);
  }

  Future<void> clearLocalData() async {
    if (_useMemoryStore) {
      _memCached.clear();
      _memPending.clear();
    } else {
      await _storage?.remove(_cachedKey);
      await _storage?.remove(_pendingKey);
    }
  }
}
