class PurchaseItemModel {
  const PurchaseItemModel({
    this.productId,
    required this.productName,
    required this.quantity,
    required this.unitCost,
    double? lineTotal,
  }) : lineTotal = lineTotal ?? (quantity * unitCost);

  final int? productId;
  final String productName;
  final int quantity;
  final double unitCost;
  final double lineTotal;

  factory PurchaseItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final cost = (json['unitCost'] as num?)?.toDouble() ?? 0.0;
    return PurchaseItemModel(
      productId: (json['productId'] as num?)?.toInt(),
      productName: json['productName']?.toString() ?? '',
      quantity: qty,
      unitCost: cost,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? (qty * cost),
    );
  }

  Map<String, dynamic> toCreateJson() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unitCost': unitCost,
  };
}

class PurchaseModel {
  const PurchaseModel({
    required this.id,
    this.purchaseNumber,
    required this.supplierName,
    required this.totalAmount,
    this.notes,
    required this.createdAt,
    required this.items,
  });

  final int id;
  final String? purchaseNumber;
  final String supplierName;
  final double totalAmount;
  final String? notes;
  final DateTime createdAt;
  final List<PurchaseItemModel> items;

  String get displayNumber =>
      (purchaseNumber != null && purchaseNumber!.trim().isNotEmpty)
      ? purchaseNumber!.trim()
      : '#$id';

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return PurchaseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      purchaseNumber: json['purchaseNumber']?.toString(),
      supplierName: json['supplierName']?.toString() ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (e) =>
                      PurchaseItemModel.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
    );
  }
}
