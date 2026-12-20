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

class ProductSyncResult {
  const ProductSyncResult({
    required this.products,
    required this.pushedCount,
  });

  final List<ProductModel> products;
  final int pushedCount;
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

  Future<ProductModel?> getProductByBarcode(String barcode) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) return null;

    final local = await _localSource.getVisibleProducts();
    for (final product in local) {
      if (product.barcode?.trim().toLowerCase() == normalized.toLowerCase()) {
        return product;
      }
    }

    try {
      final response = await _dioClient.dio.get(
        ApiConfig.productByBarcodeEndpoint(normalized),
      );
      final data = response.data;
      if (data is Map) {
        final remote = ProductModel.fromServerJson(
          Map<String, dynamic>.from(data),
        );
        await _localSource.upsertProduct(remote);
        return remote;
      }
      return null;
    } catch (_) {
      return null;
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
    double costPrice = 0.0,
    int stockQuantity = 0,
    int minStockAlert = 5,
    String? barcode,
    DateTime? expiryDate,
    String? unitName,
    String? secondaryUnitName,
    int? secondaryUnitFactor,
    double? secondaryUnitPrice,
    int? categoryId,
    String? categoryName,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final localProduct = ProductModel.createLocal(
      name: name,
      price: price,
      costPrice: costPrice,
      stockQuantity: stockQuantity,
      minStockAlert: minStockAlert,
      barcode: barcode,
      expiryDate: expiryDate,
      unitName: unitName,
      secondaryUnitName: secondaryUnitName,
      secondaryUnitFactor: secondaryUnitFactor,
      secondaryUnitPrice: secondaryUnitPrice,
      categoryId: categoryId,
      categoryName: categoryName,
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
          categoryName: remoteProduct.categoryName ?? categoryName,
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
    double? newCostPrice,
    int? newStockQuantity,
    int? newMinStockAlert,
    String? newBarcode,
    bool updateBarcode = false,
    DateTime? newExpiryDate,
    bool updateExpiryDate = false,
    String? newUnitName,
    bool updateUnitName = false,
    String? newSecondaryUnitName,
    int? newSecondaryUnitFactor,
    double? newSecondaryUnitPrice,
    bool updateSecondaryUnit = false,
    int? newCategoryId,
    String? newCategoryName,
    bool updateCategory = false,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final previousSnapshot = product;
    final nextStatus = product.syncStatus == SyncStatus.pendingCreate
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;

    final cleanedBarcode = newBarcode?.trim();
    final cleanedUnitName = newUnitName?.trim();
    final cleanedSecName = newSecondaryUnitName?.trim();
    final hasValidSec =
        cleanedSecName != null &&
        cleanedSecName.isNotEmpty &&
        newSecondaryUnitFactor != null &&
        newSecondaryUnitFactor > 1 &&
        newSecondaryUnitPrice != null &&
        newSecondaryUnitPrice > 0;

    final updatedLocal = product.copyWith(
      name: newName.trim(),
      price: newPrice,
      costPrice: newCostPrice ?? product.costPrice,
      stockQuantity: newStockQuantity ?? product.stockQuantity,
      minStockAlert: newMinStockAlert ?? product.minStockAlert,
      barcode: updateBarcode ? cleanedBarcode : product.barcode,
      clearBarcode:
          updateBarcode && (cleanedBarcode == null || cleanedBarcode.isEmpty),
      expiryDate: updateExpiryDate ? newExpiryDate : product.expiryDate,
      clearExpiryDate: updateExpiryDate && newExpiryDate == null,
      unitName: updateUnitName ? cleanedUnitName : product.unitName,
      clearUnitName:
          updateUnitName &&
          (cleanedUnitName == null || cleanedUnitName.isEmpty),
      secondaryUnitName: updateSecondaryUnit
          ? (hasValidSec ? cleanedSecName : null)
          : product.secondaryUnitName,
      secondaryUnitFactor: updateSecondaryUnit
          ? (hasValidSec ? newSecondaryUnitFactor : null)
          : product.secondaryUnitFactor,
      secondaryUnitPrice: updateSecondaryUnit
          ? (hasValidSec ? newSecondaryUnitPrice : null)
          : product.secondaryUnitPrice,
      clearSecondaryUnit: updateSecondaryUnit && !hasValidSec,
      categoryId: updateCategory ? newCategoryId : product.categoryId,
      categoryName: updateCategory ? newCategoryName : product.categoryName,
      clearCategory: updateCategory && newCategoryId == null,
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

  Future<ProductSyncResult> sync() async {
    final pushResult = await _pushPendingChanges();
    if (!pushResult.completed) {
      return ProductSyncResult(
        products: await _localSource.getVisibleProducts(),
        pushedCount: pushResult.pushedCount,
      );
    }
    final products = await pullAndMerge();
    return ProductSyncResult(
      products: products,
      pushedCount: pushResult.pushedCount,
    );
  }

  Future<({bool completed, int pushedCount})> _pushPendingChanges() async {
    final pendingItems = await _localSource.getPendingProducts();
    var pushedCount = 0;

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
                  categoryName: created.categoryName ?? item.categoryName,
                  syncStatus: SyncStatus.synced,
                  updatedAt: DateTime.now(),
                ),
              );
            } else {
              await _localSource.deleteByLocalId(item.localId);
            }
            pushedCount += 1;
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.deleteByLocalId(item.localId);
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return (completed: false, pushedCount: pushedCount);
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
            pushedCount += 1;
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.upsertProduct(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return (completed: false, pushedCount: pushedCount);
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
            pushedCount += 1;
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) {
              rethrow;
            }
            if (failure.statusCode == 404) {
              await _localSource.deleteByLocalId(item.localId);
              pushedCount += 1;
              continue;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.upsertProduct(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) {
              return (completed: false, pushedCount: pushedCount);
            }
          }
        case SyncStatus.synced:
          break;
      }
    }

    return (completed: true, pushedCount: pushedCount);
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
