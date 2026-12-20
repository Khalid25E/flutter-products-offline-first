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
    this.expiryDate,
    this.unitName,
    this.secondaryUnitName,
    this.secondaryUnitFactor,
    this.secondaryUnitPrice,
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
  final DateTime? expiryDate;
  final String? unitName;
  final String? secondaryUnitName;
  final int? secondaryUnitFactor;
  final double? secondaryUnitPrice;
  final int? categoryId;
  final String? categoryName;
  final SyncStatus syncStatus;
  final DateTime updatedAt;

  int get id => serverId ?? 0;

  bool get isLowStock => stockQuantity <= minStockAlert;

  int? get daysUntilExpiry {
    final exp = expiryDate;
    if (exp == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expDay = DateTime(exp.year, exp.month, exp.day);
    return expDay.difference(today).inDays;
  }

  bool get isExpired {
    final days = daysUntilExpiry;
    return days != null && days < 0;
  }

  bool get isExpiringSoon {
    final days = daysUntilExpiry;
    return days != null && days >= 0 && days <= 30;
  }

  bool get hasSecondaryUnit =>
      secondaryUnitName != null &&
      secondaryUnitName!.trim().isNotEmpty &&
      secondaryUnitFactor != null &&
      secondaryUnitFactor! > 1 &&
      secondaryUnitPrice != null &&
      secondaryUnitPrice! > 0;

  String get effectiveBaseUnitName =>
      (unitName != null && unitName!.trim().isNotEmpty) ? unitName!.trim() : '';

  static String serverLocalId(int serverId) => 'server_$serverId';

  factory ProductModel.createLocal({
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
    String? localId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final trimmedBarcode = barcode?.trim();
    final trimmedCategory = categoryName?.trim();
    final trimmedUnit = unitName?.trim();
    final trimmedSecUnit = secondaryUnitName?.trim();
    final hasValidSec =
        trimmedSecUnit != null &&
        trimmedSecUnit.isNotEmpty &&
        secondaryUnitFactor != null &&
        secondaryUnitFactor > 1 &&
        secondaryUnitPrice != null &&
        secondaryUnitPrice > 0;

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
      expiryDate: expiryDate,
      unitName: (trimmedUnit != null && trimmedUnit.isNotEmpty)
          ? trimmedUnit
          : null,
      secondaryUnitName: hasValidSec ? trimmedSecUnit : null,
      secondaryUnitFactor: hasValidSec ? secondaryUnitFactor : null,
      secondaryUnitPrice: hasValidSec ? secondaryUnitPrice : null,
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
    final rawExpiry = json['expiryDate'] ?? json['ExpiryDate'];
    final rawUnitName = json['unitName'] ?? json['UnitName'];
    final rawSecUnitName =
        json['secondaryUnitName'] ?? json['SecondaryUnitName'];
    final rawSecFactor =
        json['secondaryUnitFactor'] ?? json['SecondaryUnitFactor'];
    final rawSecPrice =
        json['secondaryUnitPrice'] ?? json['SecondaryUnitPrice'];
    final rawCategoryId = json['categoryId'] ?? json['CategoryId'];
    final rawCategoryName = json['categoryName'] ?? json['CategoryName'];
    final rawUpdatedAt = json['updatedAt'] ?? json['UpdatedAt'];

    final parsedId = _toInt(rawId) ?? 0;
    final parsedBarcode = rawBarcode?.toString().trim();
    final parsedUnitName = rawUnitName?.toString().trim();
    final parsedSecUnitName = rawSecUnitName?.toString().trim();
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
      expiryDate: DateTime.tryParse(rawExpiry?.toString() ?? ''),
      unitName: (parsedUnitName != null && parsedUnitName.isNotEmpty)
          ? parsedUnitName
          : null,
      secondaryUnitName:
          (parsedSecUnitName != null && parsedSecUnitName.isNotEmpty)
          ? parsedSecUnitName
          : null,
      secondaryUnitFactor: _toInt(rawSecFactor),
      secondaryUnitPrice: _toDouble(rawSecPrice),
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
      'expiryDate': expiryDate?.toIso8601String(),
      'unitName': (unitName != null && unitName!.trim().isNotEmpty)
          ? unitName!.trim()
          : null,
      'secondaryUnitName': hasSecondaryUnit ? secondaryUnitName!.trim() : null,
      'secondaryUnitFactor': hasSecondaryUnit ? secondaryUnitFactor : null,
      'secondaryUnitPrice': hasSecondaryUnit ? secondaryUnitPrice : null,
      'categoryId': categoryId,
    };
  }

  Map<String, dynamic> toServerUpdateJson() => toServerCreateJson();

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
      'expiryDate': expiryDate?.toIso8601String(),
      'unitName': unitName,
      'secondaryUnitName': secondaryUnitName,
      'secondaryUnitFactor': secondaryUnitFactor,
      'secondaryUnitPrice': secondaryUnitPrice,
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

    final rawExpiry = map['expiryDate'];
    final parsedExpiry = rawExpiry is DateTime
        ? rawExpiry
        : DateTime.tryParse(rawExpiry?.toString() ?? '');

    final parsedBarcode = map['barcode']?.toString().trim();
    final parsedUnitName = map['unitName']?.toString().trim();
    final parsedSecUnitName = map['secondaryUnitName']?.toString().trim();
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
      expiryDate: parsedExpiry,
      unitName: (parsedUnitName != null && parsedUnitName.isNotEmpty)
          ? parsedUnitName
          : null,
      secondaryUnitName:
          (parsedSecUnitName != null && parsedSecUnitName.isNotEmpty)
          ? parsedSecUnitName
          : null,
      secondaryUnitFactor: _toInt(map['secondaryUnitFactor']),
      secondaryUnitPrice: _toDouble(map['secondaryUnitPrice']),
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
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    String? unitName,
    bool clearUnitName = false,
    String? secondaryUnitName,
    int? secondaryUnitFactor,
    double? secondaryUnitPrice,
    bool clearSecondaryUnit = false,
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
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      unitName: clearUnitName ? null : (unitName ?? this.unitName),
      secondaryUnitName: clearSecondaryUnit
          ? null
          : (secondaryUnitName ?? this.secondaryUnitName),
      secondaryUnitFactor: clearSecondaryUnit
          ? null
          : (secondaryUnitFactor ?? this.secondaryUnitFactor),
      secondaryUnitPrice: clearSecondaryUnit
          ? null
          : (secondaryUnitPrice ?? this.secondaryUnitPrice),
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
