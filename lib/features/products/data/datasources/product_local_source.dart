import '../models/product_model.dart';

abstract class ProductLocalSource {
  Future<List<ProductModel>> getVisibleProducts();

  Future<List<ProductModel>> getPendingProducts();

  Future<ProductModel?> getByLocalId(String localId);

  Future<void> upsertProduct(ProductModel product);

  Future<void> upsertAll(List<ProductModel> products);

  Future<void> deleteByLocalId(String localId);

  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds);

  Future<void> clearAll();
}
