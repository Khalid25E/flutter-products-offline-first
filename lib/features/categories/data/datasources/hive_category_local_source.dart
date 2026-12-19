import 'package:hive_flutter/hive_flutter.dart';

import '../../../products/data/models/sync_status.dart';
import '../models/category_model.dart';
import 'category_local_source.dart';

class HiveCategoryLocalSource implements CategoryLocalSource {
  HiveCategoryLocalSource({
    this._box,
    this._boxName = defaultBoxName,
  });

  static const String defaultBoxName = 'categories_local_box';

  Box<Map>? _box;
  final String _boxName;

  Future<Box<Map>> _openBox() async {
    if (_box != null && _box!.isOpen) {
      return _box!;
    }
    _box = await Hive.openBox<Map>(_boxName);
    return _box!;
  }

  CategoryModel _fromDynamicMap(Map<dynamic, dynamic> raw) {
    final safeMap = raw.map<String, dynamic>(
      (key, value) => MapEntry(key.toString(), value),
    );
    return CategoryModel.fromLocalMap(safeMap);
  }

  @override
  Future<List<CategoryModel>> getVisibleCategories() async {
    final box = await _openBox();
    final items = box.values
        .map(_fromDynamicMap)
        .where((item) => item.syncStatus != SyncStatus.pendingDelete)
        .toList();
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  @override
  Future<List<CategoryModel>> getPendingCategories() async {
    final box = await _openBox();
    final items = box.values
        .map(_fromDynamicMap)
        .where((item) => item.syncStatus != SyncStatus.synced)
        .toList();
    items.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    return items;
  }

  @override
  Future<CategoryModel?> getByLocalId(String localId) async {
    final box = await _openBox();
    final raw = box.get(localId);
    if (raw == null) return null;
    return _fromDynamicMap(raw);
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    final box = await _openBox();
    await box.put(category.localId, category.toLocalMap());
  }

  @override
  Future<void> upsertAll(List<CategoryModel> categories) async {
    if (categories.isEmpty) return;
    final box = await _openBox();
    await box.putAll({
      for (final category in categories) category.localId: category.toLocalMap(),
    });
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
