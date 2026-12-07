import 'package:hive_flutter/hive_flutter.dart';

import '../models/product_model.dart';
import 'product_local_source.dart';

class HiveProductLocalSource implements ProductLocalSource {
  HiveProductLocalSource({
    this._box,
    this._boxName = defaultBoxName,
  });

  static const String defaultBoxName = 'products_local_box';

  Box<Map>? _box;
  final String _boxName;

  Future<Box<Map>> _openBox() async {
    if (_box != null && _box!.isOpen) {
      return _box!;
    }
    _box = await Hive.openBox<Map>(_boxName);
    return _box!;
  }

  ProductModel _fromDynamicMap(Map<dynamic, dynamic> raw) {
    final safeMap = raw.map<String, dynamic>(
      (key, value) => MapEntry(key.toString(), value),
    );
    return ProductModel.fromLocalMap(safeMap);
  }

  @override
  Future<List<ProductModel>> getVisibleProducts() async {
    final box = await _openBox();
    final items = box.values
        .map(_fromDynamicMap)
        .where((item) => item.syncStatus != SyncStatus.pendingDelete)
        .toList();
    items.sort((a, b) {
      final dateCmp = b.updatedAt.compareTo(a.updatedAt);
      if (dateCmp != 0) return dateCmp;
      return a.localId.compareTo(b.localId);
    });
    return items;
  }

  @override
  Future<List<ProductModel>> getPendingProducts() async {
    final box = await _openBox();
    final items = box.values
        .map(_fromDynamicMap)
        .where((item) => item.syncStatus != SyncStatus.synced)
        .toList();
    items.sort((a, b) {
      final dateCmp = a.updatedAt.compareTo(b.updatedAt);
      if (dateCmp != 0) return dateCmp;
      return a.localId.compareTo(b.localId);
    });
    return items;
  }

  @override
  Future<ProductModel?> getByLocalId(String localId) async {
    final box = await _openBox();
    final raw = box.get(localId);
    if (raw == null) return null;
    return _fromDynamicMap(raw);
  }

  @override
  Future<void> upsertProduct(ProductModel product) async {
    final box = await _openBox();
    await box.put(product.localId, product.toLocalMap());
  }

  @override
  Future<void> upsertAll(List<ProductModel> products) async {
    if (products.isEmpty) return;
    final box = await _openBox();
    final entries = <String, Map<String, dynamic>>{
      for (final product in products) product.localId: product.toLocalMap(),
    };
    await box.putAll(entries);
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    final box = await _openBox();
    await box.delete(localId);
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    final box = await _openBox();
    final keysToDelete = <dynamic>[];
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw == null) continue;
      final item = _fromDynamicMap(raw);
      if (item.syncStatus == SyncStatus.synced &&
          (item.serverId == null || !activeServerIds.contains(item.serverId))) {
        keysToDelete.add(key);
      }
    }
    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }

  @override
  Future<void> clearAll() async {
    final box = await _openBox();
    await box.clear();
  }
}
