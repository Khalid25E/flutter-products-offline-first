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

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unitCost': unitCost,
    'lineTotal': lineTotal,
  };
}

class PurchaseModel {
  const PurchaseModel({
    required this.id,
    this.localId,
    this.purchaseNumber,
    required this.supplierName,
    required this.totalAmount,
    this.notes,
    required this.createdAt,
    required this.items,
    this.isPendingSync = false,
  });

  final int id;
  final String? localId;
  final String? purchaseNumber;
  final String supplierName;
  final double totalAmount;
  final String? notes;
  final DateTime createdAt;
  final List<PurchaseItemModel> items;
  final bool isPendingSync;

  String get displayNumber {
    if (purchaseNumber != null && purchaseNumber!.trim().isNotEmpty) {
      return purchaseNumber!.trim();
    }
    if (isPendingSync) return '#LOCAL';
    return '#$id';
  }

  factory PurchaseModel.createOffline({
    required String supplierName,
    String? notes,
    required List<PurchaseItemModel> items,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final total = items.fold<double>(0.0, (sum, i) => sum + i.lineTotal);
    return PurchaseModel(
      id: -timestamp.microsecondsSinceEpoch,
      localId: 'local_pur_${timestamp.microsecondsSinceEpoch}',
      supplierName: supplierName.trim(),
      totalAmount: total,
      notes: (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null,
      createdAt: timestamp,
      items: items,
      isPendingSync: true,
    );
  }

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return PurchaseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      localId: json['localId']?.toString(),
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
      isPendingSync: json['isPendingSync'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'localId': localId,
    'purchaseNumber': purchaseNumber,
    'supplierName': supplierName,
    'totalAmount': totalAmount,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'items': items.map((e) => e.toJson()).toList(),
    'isPendingSync': isPendingSync,
  };
}
