import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../products/data/models/sync_status.dart';
import '../datasources/category_local_source.dart';
import '../models/category_model.dart';

class CategoryMutationResult {
  const CategoryMutationResult({
    required this.syncedWithServer,
    this.category,
  });

  final bool syncedWithServer;
  final CategoryModel? category;
}

class CategoryRepository {
  CategoryRepository({
    required this._dioClient,
    required this._localSource,
  });

  final DioClient _dioClient;
  final CategoryLocalSource _localSource;

  bool _isClientRollbackError(ApiFailure failure) {
    final code = failure.statusCode;
    return code != null && code >= 400 && code < 500 && code != 401;
  }

  bool _isConnectivityOrServerError(ApiFailure failure) {
    final code = failure.statusCode;
    return code == null || code >= 500;
  }

  Future<List<CategoryModel>> getVisibleLocalCategories() =>
      _localSource.getVisibleCategories();

  Future<void> clearLocalData() => _localSource.clearAll();

  Future<List<CategoryModel>> fetchRemoteCategories() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.categoriesEndpoint);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (item) => CategoryModel.fromServerJson(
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

  Future<CategoryModel?> _postRemote(CategoryModel category) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.categoriesEndpoint,
        data: category.toServerUpsertJson(),
      );
      final data = response.data;
      if (data is Map) {
        return CategoryModel.fromServerJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> _putRemote(CategoryModel category) async {
    final serverId = category.serverId;
    if (serverId == null) return;
    try {
      await _dioClient.dio.put(
        ApiConfig.categoryByIdEndpoint(serverId),
        data: category.toServerUpsertJson(),
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> _deleteRemote(int serverId) async {
    try {
      await _dioClient.dio.delete(ApiConfig.categoryByIdEndpoint(serverId));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CategoryMutationResult> addCategory({
    required String name,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final local = CategoryModel.createLocal(name: name);
    await _localSource.upsertCategory(local);
    if (onLocalSaved != null) await onLocalSaved();

    if (!isOnline) {
      return CategoryMutationResult(syncedWithServer: false, category: local);
    }

    try {
      final remote = await _postRemote(local);
      if (remote != null && remote.serverId != null) {
        final synced = remote.copyWith(
          localId: CategoryModel.serverLocalId(remote.serverId!),
          syncStatus: SyncStatus.synced,
          updatedAt: DateTime.now(),
        );
        await _localSource.deleteByLocalId(local.localId);
        await _localSource.upsertCategory(synced);
        return CategoryMutationResult(syncedWithServer: true, category: synced);
      }
      await _localSource.deleteByLocalId(local.localId);
      await pullAndMerge();
      return const CategoryMutationResult(syncedWithServer: true);
    } on ApiFailure catch (failure) {
      if (_isClientRollbackError(failure)) {
        await _localSource.deleteByLocalId(local.localId);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return CategoryMutationResult(syncedWithServer: false, category: local);
      }
      rethrow;
    }
  }

  Future<CategoryMutationResult> editCategory({
    required CategoryModel category,
    required String newName,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    final previous = category;
    final nextStatus = category.syncStatus == SyncStatus.pendingCreate
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;
    final updated = category.copyWith(
      name: newName.trim(),
      syncStatus: nextStatus,
      updatedAt: DateTime.now(),
    );
    await _localSource.upsertCategory(updated);
    if (onLocalSaved != null) await onLocalSaved();

    if (!isOnline || updated.serverId == null) {
      return CategoryMutationResult(syncedWithServer: false, category: updated);
    }

    try {
      await _putRemote(updated);
      final synced = updated.copyWith(
        syncStatus: SyncStatus.synced,
        updatedAt: DateTime.now(),
      );
      await _localSource.upsertCategory(synced);
      return CategoryMutationResult(syncedWithServer: true, category: synced);
    } on ApiFailure catch (failure) {
      if (_isClientRollbackError(failure)) {
        await _localSource.upsertCategory(previous);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return CategoryMutationResult(
          syncedWithServer: false,
          category: updated,
        );
      }
      rethrow;
    }
  }

  Future<CategoryMutationResult> deleteCategory({
    required CategoryModel category,
    required bool isOnline,
    Future<void> Function()? onLocalSaved,
  }) async {
    if (category.serverId == null) {
      await _localSource.deleteByLocalId(category.localId);
      if (onLocalSaved != null) await onLocalSaved();
      return const CategoryMutationResult(syncedWithServer: true);
    }

    final previous = category;
    final pendingDelete = category.copyWith(
      syncStatus: SyncStatus.pendingDelete,
      updatedAt: DateTime.now(),
    );
    await _localSource.upsertCategory(pendingDelete);
    if (onLocalSaved != null) await onLocalSaved();

    if (!isOnline) {
      return CategoryMutationResult(
        syncedWithServer: false,
        category: pendingDelete,
      );
    }

    try {
      await _deleteRemote(category.serverId!);
      await _localSource.deleteByLocalId(category.localId);
      return const CategoryMutationResult(syncedWithServer: true);
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 404) {
        await _localSource.deleteByLocalId(category.localId);
        return const CategoryMutationResult(syncedWithServer: true);
      }
      if (_isClientRollbackError(failure)) {
        await _localSource.upsertCategory(previous);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return CategoryMutationResult(
          syncedWithServer: false,
          category: pendingDelete,
        );
      }
      rethrow;
    }
  }

  Future<List<CategoryModel>> sync() async {
    final pushedOk = await _pushPending();
    if (!pushedOk) return _localSource.getVisibleCategories();
    return pullAndMerge();
  }

  Future<bool> _pushPending() async {
    final pending = await _localSource.getPendingCategories();
    for (final item in pending) {
      switch (item.syncStatus) {
        case SyncStatus.pendingCreate:
          try {
            final created = await _postRemote(item);
            if (created != null && created.serverId != null) {
              await _localSource.deleteByLocalId(item.localId);
              await _localSource.upsertCategory(
                created.copyWith(
                  localId: CategoryModel.serverLocalId(created.serverId!),
                  syncStatus: SyncStatus.synced,
                  updatedAt: DateTime.now(),
                ),
              );
            } else {
              await _localSource.deleteByLocalId(item.localId);
            }
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) rethrow;
            if (_isClientRollbackError(failure)) {
              await _localSource.deleteByLocalId(item.localId);
              continue;
            }
            if (_isConnectivityOrServerError(failure)) return false;
          }
        case SyncStatus.pendingUpdate:
          if (item.serverId == null) {
            await _localSource.deleteByLocalId(item.localId);
            continue;
          }
          try {
            await _putRemote(item);
            await _localSource.upsertCategory(
              item.copyWith(
                syncStatus: SyncStatus.synced,
                updatedAt: DateTime.now(),
              ),
            );
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) rethrow;
            if (_isClientRollbackError(failure)) {
              await _localSource.upsertCategory(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) return false;
          }
        case SyncStatus.pendingDelete:
          if (item.serverId == null) {
            await _localSource.deleteByLocalId(item.localId);
            continue;
          }
          try {
            await _deleteRemote(item.serverId!);
            await _localSource.deleteByLocalId(item.localId);
          } on ApiFailure catch (failure) {
            if (failure.statusCode == 401) rethrow;
            if (failure.statusCode == 404) {
              await _localSource.deleteByLocalId(item.localId);
              continue;
            }
            if (_isClientRollbackError(failure)) {
              await _localSource.upsertCategory(
                item.copyWith(syncStatus: SyncStatus.synced),
              );
              continue;
            }
            if (_isConnectivityOrServerError(failure)) return false;
          }
        case SyncStatus.synced:
          break;
      }
    }
    return true;
  }

  Future<List<CategoryModel>> pullAndMerge() async {
    final remoteCategories = await fetchRemoteCategories();
    final pending = await _localSource.getPendingCategories();
    final protectedIds = pending
        .where(
          (c) =>
              c.serverId != null &&
              (c.syncStatus == SyncStatus.pendingUpdate ||
                  c.syncStatus == SyncStatus.pendingDelete),
        )
        .map((c) => c.serverId!)
        .toSet();

    final activeIds = <int>{};
    final toUpsert = <CategoryModel>[];
    for (final remote in remoteCategories) {
      final serverId = remote.serverId;
      if (serverId == null) continue;
      activeIds.add(serverId);
      if (!protectedIds.contains(serverId)) {
        toUpsert.add(
          remote.copyWith(
            localId: CategoryModel.serverLocalId(serverId),
            syncStatus: SyncStatus.synced,
          ),
        );
      }
    }

    await _localSource.upsertAll(toUpsert);
    await _localSource.clearSyncedNotInServerIds(activeIds);
    return _localSource.getVisibleCategories();
  }
}
