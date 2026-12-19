import 'sync_status.dart';

export 'sync_status.dart';

class ProductModel {
  const ProductModel({
    required this.localId,
    this.serverId,
    required this.name,
    required this.price,
    this.costPrice = 0.0,
    this.stockQuantity = 0,
    this.minStockAlert = 5,
    this.barcode,
    this.categoryId,
    this.categoryName,
    this.syncStatus = SyncStatus.synced,
    required this.updatedAt,
  });

  final String localId;
  final int? serverId;
  final String name;
  final double price;
  final double costPrice;
  final int stockQuantity;
  final int minStockAlert;
  final String? barcode;
  final int? categoryId;
  final String? categoryName;
  final SyncStatus syncStatus;
  final DateTime updatedAt;

  int get id => serverId ?? 0;

  bool get isLowStock => stockQuantity <= minStockAlert;

  static String serverLocalId(int serverId) => 'server_$serverId';

  factory ProductModel.createLocal({
    required String name,
    required double price,
    double costPrice = 0.0,
    int stockQuantity = 0,
    int minStockAlert = 5,
    String? barcode,
    int? categoryId,
    String? categoryName,
    String? localId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final trimmedBarcode = barcode?.trim();
    final trimmedCategory = categoryName?.trim();
    return ProductModel(
      localId: localId ?? 'local_${timestamp.microsecondsSinceEpoch}',
      serverId: null,
      name: name.trim(),
      price: price,
      costPrice: costPrice,
      stockQuantity: stockQuantity,
      minStockAlert: minStockAlert,
      barcode: (trimmedBarcode != null && trimmedBarcode.isNotEmpty)
          ? trimmedBarcode
          : null,
      categoryId: categoryId,
      categoryName: (trimmedCategory != null && trimmedCategory.isNotEmpty)
          ? trimmedCategory
          : null,
      syncStatus: SyncStatus.pendingCreate,
      updatedAt: timestamp,
    );
  }

  factory ProductModel.fromServerJson(
    Map<String, dynamic> json, {
    DateTime? updatedAt,
  }) {
    final rawId = json['id'] ?? json['Id'] ?? 0;
    final rawName = json['name'] ?? json['Name'] ?? '';
    final rawPrice = json['price'] ?? json['Price'] ?? 0;
    final rawCostPrice = json['costPrice'] ?? json['CostPrice'] ?? 0;
    final rawStock = json['stockQuantity'] ?? json['StockQuantity'] ?? 0;
    final rawMinAlert = json['minStockAlert'] ?? json['MinStockAlert'] ?? 5;
    final rawBarcode = json['barcode'] ?? json['Barcode'];
    final rawCategoryId = json['categoryId'] ?? json['CategoryId'];
    final rawCategoryName = json['categoryName'] ?? json['CategoryName'];
    final rawUpdatedAt = json['updatedAt'] ?? json['UpdatedAt'];

    final parsedId = _toInt(rawId) ?? 0;
    final parsedBarcode = rawBarcode?.toString().trim();
    final parsedCategoryName = rawCategoryName?.toString().trim();

    return ProductModel(
      localId: serverLocalId(parsedId),
      serverId: parsedId,
      name: rawName.toString(),
      price: _toDouble(rawPrice) ?? 0.0,
      costPrice: _toDouble(rawCostPrice) ?? 0.0,
      stockQuantity: _toInt(rawStock) ?? 0,
      minStockAlert: _toInt(rawMinAlert) ?? 5,
      barcode: (parsedBarcode != null && parsedBarcode.isNotEmpty)
          ? parsedBarcode
          : null,
      categoryId: _toInt(rawCategoryId),
      categoryName: (parsedCategoryName != null && parsedCategoryName.isNotEmpty)
          ? parsedCategoryName
          : null,
      syncStatus: SyncStatus.synced,
      updatedAt:
          updatedAt ??
          DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) =>
      ProductModel.fromServerJson(json);

  Map<String, dynamic> toServerCreateJson() {
    return {
      'name': name.trim(),
      'price': price,
      'costPrice': costPrice,
      'stockQuantity': stockQuantity,
      'minStockAlert': minStockAlert,
      'barcode': (barcode != null && barcode!.trim().isNotEmpty)
          ? barcode!.trim()
          : null,
      'categoryId': categoryId,
    };
  }

  Map<String, dynamic> toServerUpdateJson() {
    return {
      'name': name.trim(),
      'price': price,
      'costPrice': costPrice,
      'stockQuantity': stockQuantity,
      'minStockAlert': minStockAlert,
      'barcode': (barcode != null && barcode!.trim().isNotEmpty)
          ? barcode!.trim()
          : null,
      'categoryId': categoryId,
    };
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'localId': localId,
      'serverId': serverId,
      'name': name,
      'price': price,
      'costPrice': costPrice,
      'stockQuantity': stockQuantity,
      'minStockAlert': minStockAlert,
      'barcode': barcode,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'syncStatus': syncStatus.name,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProductModel.fromLocalMap(Map<String, dynamic> map) {
    final rawUpdatedAt = map['updatedAt'];
    final parsedUpdatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ?? DateTime.now();

    final parsedBarcode = map['barcode']?.toString().trim();
    final parsedCategoryName = map['categoryName']?.toString().trim();

    return ProductModel(
      localId: map['localId']?.toString() ?? '',
      serverId: _toInt(map['serverId']),
      name: map['name']?.toString() ?? '',
      price: _toDouble(map['price']) ?? 0.0,
      costPrice: _toDouble(map['costPrice']) ?? 0.0,
      stockQuantity: _toInt(map['stockQuantity']) ?? 0,
      minStockAlert: _toInt(map['minStockAlert']) ?? 5,
      barcode: (parsedBarcode != null && parsedBarcode.isNotEmpty)
          ? parsedBarcode
          : null,
      categoryId: _toInt(map['categoryId']),
      categoryName: (parsedCategoryName != null && parsedCategoryName.isNotEmpty)
          ? parsedCategoryName
          : null,
      syncStatus: SyncStatus.fromName(map['syncStatus']?.toString()),
      updatedAt: parsedUpdatedAt,
    );
  }

  ProductModel copyWith({
    String? localId,
    int? serverId,
    bool clearServerId = false,
    String? name,
    double? price,
    double? costPrice,
    int? stockQuantity,
    int? minStockAlert,
    String? barcode,
    bool clearBarcode = false,
    int? categoryId,
    bool clearCategory = false,
    String? categoryName,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      localId: localId ?? this.localId,
      serverId: clearServerId ? null : (serverId ?? this.serverId),
      name: name ?? this.name,
      price: price ?? this.price,
      costPrice: costPrice ?? this.costPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategory ? null : (categoryName ?? this.categoryName),
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }
}
