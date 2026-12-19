import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../products/data/models/sync_status.dart';
import '../models/category_model.dart';
import 'category_local_source.dart';

class DriftCategoryLocalSource implements CategoryLocalSource {
  DriftCategoryLocalSource(this._database);

  final AppDatabase _database;

  @override
  Future<List<CategoryModel>> getVisibleCategories() async {
    final rows =
        await (_database.select(_database.categoriesTable)
              ..where(
                (tbl) =>
                    tbl.syncStatus.isNotValue(SyncStatus.pendingDelete.name),
              )
              ..orderBy([
                (tbl) => OrderingTerm.asc(tbl.name),
                (tbl) => OrderingTerm.asc(tbl.localId),
              ]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<List<CategoryModel>> getPendingCategories() async {
    final rows =
        await (_database.select(_database.categoriesTable)
              ..where(
                (tbl) => tbl.syncStatus.isNotValue(SyncStatus.synced.name),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.updatedAt)]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<CategoryModel?> getByLocalId(String localId) async {
    final row = await (_database.select(
      _database.categoriesTable,
    )..where((tbl) => tbl.localId.equals(localId))).getSingleOrNull();
    return row == null ? null : _toModel(row);
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    await _database
        .into(_database.categoriesTable)
        .insertOnConflictUpdate(_toCompanion(category));
  }

  @override
  Future<void> upsertAll(List<CategoryModel> categories) async {
    if (categories.isEmpty) return;
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.categoriesTable,
        categories.map(_toCompanion).toList(),
      );
    });
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    await (_database.delete(
      _database.categoriesTable,
    )..where((tbl) => tbl.localId.equals(localId))).go();
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    await (_database.delete(_database.categoriesTable)..where((tbl) {
          final isSynced = tbl.syncStatus.equals(SyncStatus.synced.name);
          if (activeServerIds.isEmpty) {
            return isSynced;
          }
          return isSynced &
              (tbl.serverId.isNull() | tbl.serverId.isNotIn(activeServerIds));
        }))
        .go();
  }

  @override
  Future<void> clearAll() async {
    await _database.delete(_database.categoriesTable).go();
  }

  CategoryModel _toModel(CategoryRow row) {
    return CategoryModel(
      localId: row.localId,
      serverId: row.serverId,
      name: row.name,
      syncStatus: SyncStatus.fromName(row.syncStatus),
      updatedAt: row.updatedAt,
    );
  }

  CategoriesTableCompanion _toCompanion(CategoryModel category) {
    return CategoriesTableCompanion(
      localId: Value(category.localId),
      serverId: Value(category.serverId),
      name: Value(category.name),
      syncStatus: Value(category.syncStatus.name),
      updatedAt: Value(category.updatedAt),
    );
  }
}
