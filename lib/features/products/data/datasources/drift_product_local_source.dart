import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../models/product_model.dart';
import 'product_local_source.dart';

class DriftProductLocalSource implements ProductLocalSource {
  DriftProductLocalSource(this._database);

  final AppDatabase _database;

  @override
  Future<List<ProductModel>> getVisibleProducts() async {
    final rows =
        await (_database.select(_database.productsTable)
              ..where(
                (tbl) =>
                    tbl.syncStatus.isNotValue(SyncStatus.pendingDelete.name),
              )
              ..orderBy([
                (tbl) => OrderingTerm.desc(tbl.updatedAt),
                (tbl) => OrderingTerm.asc(tbl.localId),
              ]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<List<ProductModel>> getPendingProducts() async {
    final rows =
        await (_database.select(_database.productsTable)
              ..where(
                (tbl) => tbl.syncStatus.isNotValue(SyncStatus.synced.name),
              )
              ..orderBy([
                (tbl) => OrderingTerm.asc(tbl.updatedAt),
                (tbl) => OrderingTerm.asc(tbl.localId),
              ]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<ProductModel?> getByLocalId(String localId) async {
    final row = await (_database.select(
      _database.productsTable,
    )..where((tbl) => tbl.localId.equals(localId))).getSingleOrNull();
    return row == null ? null : _toModel(row);
  }

  @override
  Future<void> upsertProduct(ProductModel product) async {
    await _database
        .into(_database.productsTable)
        .insertOnConflictUpdate(_toCompanion(product));
  }

  @override
  Future<void> upsertAll(List<ProductModel> products) async {
    if (products.isEmpty) return;
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.productsTable,
        products.map(_toCompanion).toList(),
      );
    });
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    await (_database.delete(
      _database.productsTable,
    )..where((tbl) => tbl.localId.equals(localId))).go();
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    await (_database.delete(_database.productsTable)..where((tbl) {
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
    await _database.delete(_database.productsTable).go();
  }

  ProductModel _toModel(ProductRow row) {
    return ProductModel(
      localId: row.localId,
      serverId: row.serverId,
      name: row.name,
      price: row.price,
      costPrice: row.costPrice,
      stockQuantity: row.stockQuantity,
      minStockAlert: row.minStockAlert,
      barcode: row.barcode,
      expiryDate: row.expiryDate,
      unitName: row.unitName,
      secondaryUnitName: row.secondaryUnitName,
      secondaryUnitFactor: row.secondaryUnitFactor,
      secondaryUnitPrice: row.secondaryUnitPrice,
      categoryId: row.categoryId,
      categoryName: row.categoryName,
      syncStatus: SyncStatus.fromName(row.syncStatus),
      updatedAt: row.updatedAt,
    );
  }

  ProductsTableCompanion _toCompanion(ProductModel product) {
    return ProductsTableCompanion(
      localId: Value(product.localId),
      serverId: Value(product.serverId),
      name: Value(product.name),
      price: Value(product.price),
      costPrice: Value(product.costPrice),
      stockQuantity: Value(product.stockQuantity),
      minStockAlert: Value(product.minStockAlert),
      barcode: Value(product.barcode),
      expiryDate: Value(product.expiryDate),
      unitName: Value(product.unitName),
      secondaryUnitName: Value(product.secondaryUnitName),
      secondaryUnitFactor: Value(product.secondaryUnitFactor),
      secondaryUnitPrice: Value(product.secondaryUnitPrice),
      categoryId: Value(product.categoryId),
      categoryName: Value(product.categoryName),
      syncStatus: Value(product.syncStatus.name),
      updatedAt: Value(product.updatedAt),
    );
  }
}
