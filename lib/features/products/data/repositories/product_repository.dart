import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../datasources/product_local_source.dart';
import '../models/product_model.dart';

class ProductMutationResult {
  const ProductMutationResult({
    required this.syncedWithServer,
    this.product,
  });

  final bool syncedWithServer;
  final ProductModel? product;
}

class ProductRepository {
  ProductRepository({
    required this._dioClient,
    required this._localSource,
  });

  final DioClient _dioClient;
  final ProductLocalSource _localSource;

  bool _isClientRollbackError(ApiFailure failure) {
    final code = failure.statusCode;
    return code != null && code >= 400 && code < 500 && code != 401;
  }

  bool _isConnectivityOrServerError(ApiFailure failure) {
    final code = failure.statusCode;
    return code == null || code >= 500;
  }

  Future<List<ProductModel>> getVisibleLocalProducts() {
    return _localSource.getVisibleProducts();
  }

  Future<List<ProductModel>> getPendingLocalProducts() {
    return _localSource.getPendingProducts();
  }

  Future<void> clearLocalData() {
    return _localSource.clearAll();
  }

  Future<List<ProductModel>> fetchRemoteProducts() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.productsEndpoint);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (item) => ProductModel.fromServerJson(
                Map<String, dynamic>.from(item),
              ),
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
        return ProductModel.fromServerJson(Map<String, dynamic>.from(data));
      }
      throw const ApiFailure(message: 'تعذّر قراءة بيانات المنتج.');
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ProductModel?> _postRemoteProduct(ProductModel product) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.productsEndpoint,
        data: product.toServerCreateJson(),
      );
      final data = response.data;
      if (data is Map) {
        return ProductModel.fromServerJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> _putRemoteProduct(ProductModel product) async {
    final serverId = product.serverId;
    if (serverId == null) return;
    try {
      await _dioClient.dio.put(
        ApiConfig.productByIdEndpoint(serverId),
        data: product.toServerUpdateJson(),
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> _deleteRemoteProduct(int serverId) async {
    try {
      await _dioClient.dio.delete(ApiConfig.productByIdEndpoint(serverId));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ProductMutationResult> addProduct({
    required String name,
    required double price,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final localProduct = ProductModel.createLocal(
      name: name,
      price: price,
    );

    await _localSource.upsertProduct(localProduct);
    if (onLocalSaved != null) {
      await onLocalSaved();
    }

    if (!isOnline) {
      return ProductMutationResult(
        syncedWithServer: false,
        product: localProduct,
      );
    }

    try {
      final remoteProduct = await _postRemoteProduct(localProduct);
      if (remoteProduct != null && remoteProduct.serverId != null) {
        final syncedProduct = remoteProduct.copyWith(
          localId: ProductModel.serverLocalId(remoteProduct.serverId!),
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        );
        await _localSource.deleteByLocalId(localProduct.localId);
        await _localSource.upsertProduct(syncedProduct);
        return ProductMutationResult(
          syncedWithServer: true,
          product: syncedProduct,
        );
      }

      // Server returned 201 without body: clean temporary row and pull fresh data.
      await _localSource.deleteByLocalId(localProduct.localId);
      await pullAndMerge();
      return const ProductMutationResult(syncedWithServer: true);
    } on ApiFailure catch (failure) {
      if (_isClientRollbackError(failure)) {
        await _localSource.deleteByLocalId(localProduct.localId);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return ProductMutationResult(
          syncedWithServer: false,
          product: localProduct,
        );
      }
      rethrow;
    }
  }

  Future<ProductMutationResult> editProduct({
    required ProductModel product,
    required String newName,
    required double newPrice,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final previousSnapshot = product;
    final nextStatus = product.syncStatus == SyncStatus.pendingCreate
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;

    final updatedLocal = product.copyWith(
      name: newName.trim(),
      price: newPrice,
      syncStatus: nextStatus,
      updatedAt: DateTime.now(),
    );

    await _localSource.upsertProduct(updatedLocal);
    if (onLocalSaved != null) {
      await onLocalSaved();
    }

    if (!isOnline || updatedLocal.serverId == null) {
      return ProductMutationResult(
        syncedWithServer: false,
        product: updatedLocal,
      );
    }

    try {
      await _putRemoteProduct(updatedLocal);
      final syncedProduct = updatedLocal.copyWith(
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await _localSource.upsertProduct(syncedProduct);
      return ProductMutationResult(
        syncedWithServer: true,
        product: syncedProduct,
      );
    } on ApiFailure catch (failure) {
      if (_isClientRollbackError(failure)) {
        await _localSource.upsertProduct(previousSnapshot);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return ProductMutationResult(
          syncedWithServer: false,
          product: updatedLocal,
        );
      }
      rethrow;
    }
  }

  Future<void> deleteLocallyOnly(ProductModel product) async {
    await _localSource.deleteByLocalId(product.localId);
  }

  Future<ProductMutationResult> deletePermanently({
    required ProductModel product,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    if (product.serverId == null) {
      await _localSource.deleteByLocalId(product.localId);
      if (onLocalSaved != null) {
        await onLocalSaved();
      }
      return const ProductMutationResult(syncedWithServer: true);
    }

    final previousSnapshot = product;
    final pendingDeleteProduct = product.copyWith(
      syncStatus: SyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );

    await _localSource.upsertProduct(pendingDeleteProduct);
    if (onLocalSaved != null) {
      await onLocalSaved();
    }

    if (!isOnline) {
      return ProductMutationResult(
        syncedWithServer: false,
        product: pendingDeleteProduct,
      );
    }

    try {
      await _deleteRemoteProduct(product.serverId!);
      await _localSource.deleteByLocalId(product.localId);
      return const ProductMutationResult(syncedWithServer: true);
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 404) {
        await _localSource.deleteByLocalId(product.localId);
        return const ProductMutationResult(syncedWithServer: true);
      }
      if (_isClientRollbackError(failure)) {
        await _localSource.upsertProduct(previousSnapshot);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return ProductMutationResult(
          syncedWithServer: false,
          product: pendingDeleteProduct,
        );
      }
      rethrow;
    }
  }

  Future<List<ProductModel>> sync() async {
    final pushCompleted = await _pushPendingChanges();
    if (!pushCompleted) {
      return _localSource.getVisibleProducts();
    }
    return pullAndMerge();
  }

  Future<bool> _pushPendingChanges() async {
    final pendingItems = await _localSource.getPendingProducts();

    for (final item in pendingItems) {
      switch (item.syncStatus) {
        case SyncStatus.pendingCreate:
          try {
            final created = await _postRemoteProduct(item);
            if (created != null && created.serverId != null) {
              await _localSource.deleteByLocalId(item.localId);
              await _localSource.upsertProduct(
                created.copyWith(
                  localId: ProductModel.serverLocalId(created.serverId!),
                  syncStatus: SyncStatus.synced,
                  updatedAt: DateTime.now(),
                ),
              );
            } else {
              await _localSource.deleteByLocalId(item.localId);
            }
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.deleteByLocalId(item.localId);
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return false;
            }
          }
        case SyncStatus.pendingUpdate:
          if (item.serverId == null) {
            await _localSource.deleteByLocalId(item.localId);
            continue;
          }
          try {
            await _putRemoteProduct(item);
            await _localSource.upsertProduct(
              item.copyWith(
                syncStatus: SyncStatus.synced,
                updatedAt: DateTime.now(),
              ),
            );
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (_isClientRollbackError(failure)) {
              // Mark as synced so Stage 2 Pull & Merge overwrites with the server version (or removes if 404).
              await _localSource.upsertProduct(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return false;
            }
          }
        case SyncStatus.pendingDelete:
          if (item.serverId == null) {
            await _localSource.deleteByLocalId(item.localId);
            continue;
          }
          try {
            await _deleteRemoteProduct(item.serverId!);
            await _localSource.deleteByLocalId(item.localId);
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (failure.statusCode == 404) {
              await _localSource.deleteByLocalId(item.localId);
              continue;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.upsertProduct(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return false;
            }
          }
        case SyncStatus.synced:
          break;
      }
    }

    return true;
  }

  Future<List<ProductModel>> pullAndMerge() async {
    final remoteProducts = await fetchRemoteProducts();
    final pendingItems = await _localSource.getPendingProducts();

    final protectedServerIds = pendingItems
        .where(
          (item) =>
              item.serverId != null &&
              (item.syncStatus == SyncStatus.pendingUpdate ||
                  item.syncStatus == SyncStatus.pendingDelete),
        )
        .map((item) => item.serverId!)
        .toSet();

    final activeServerIds = <int>{};
    final toUpsert = <ProductModel>[];

    for (final remote in remoteProducts) {
      final serverId = remote.serverId;
      if (serverId == null) continue;
      activeServerIds.add(serverId);

      if (!protectedServerIds.contains(serverId)) {
        toUpsert.add(
          remote.copyWith(
            localId: ProductModel.serverLocalId(serverId),
            syncStatus: SyncStatus.synced,
          ),
        );
      }
    }

    await _localSource.upsertAll(toUpsert);
    await _localSource.clearSyncedNotInServerIds(activeServerIds);

    return _localSource.getVisibleProducts();
  }
}
