import '../models/category_model.dart';

abstract class CategoryLocalSource {
  Future<List<CategoryModel>> getVisibleCategories();

  Future<List<CategoryModel>> getPendingCategories();

  Future<CategoryModel?> getByLocalId(String localId);

  Future<void> upsertCategory(CategoryModel category);

  Future<void> upsertAll(List<CategoryModel> categories);

  Future<void> deleteByLocalId(String localId);

  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds);

  Future<void> clearAll();
}
