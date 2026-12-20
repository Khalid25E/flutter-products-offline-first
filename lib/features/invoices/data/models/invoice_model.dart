import 'dart:convert';

import '../../../products/data/models/sync_status.dart';

class InvoiceItemModel {
  const InvoiceItemModel({
    this.id,
    this.productId,
    required this.productName,
    required this.quantity,
    this.returnedQuantity = 0,
    required this.unitPrice,
    this.unitCostPrice,
    double? lineTotal,
  }) : lineTotal = lineTotal ?? (quantity * unitPrice);

  final int? id;
  final int? productId;
  final String productName;
  final int quantity;
  final int returnedQuantity;
  final double unitPrice;
  final double? unitCostPrice;
  final double lineTotal;

  int get returnableQuantity => (quantity - returnedQuantity).clamp(0, quantity);

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final price = (json['unitPrice'] as num?)?.toDouble() ?? 0.0;
    return InvoiceItemModel(
      id: (json['id'] as num?)?.toInt(),
      productId: (json['productId'] as num?)?.toInt(),
      productName: json['productName']?.toString() ?? '',
      quantity: qty,
      returnedQuantity: (json['returnedQuantity'] as num?)?.toInt() ?? 0,
      unitPrice: price,
      unitCostPrice: (json['unitCostPrice'] as num?)?.toDouble(),
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? (qty * price),
    );
  }

  Map<String, dynamic> toServerCreateJson() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unitPrice': unitPrice,
  };

  Map<String, dynamic> toMap() => {
    'id': id,
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'returnedQuantity': returnedQuantity,
    'unitPrice': unitPrice,
    'unitCostPrice': unitCostPrice,
    'lineTotal': lineTotal,
  };
}

class InvoiceModel {
  InvoiceModel({
    required this.localId,
    this.serverId,
    required this.clientInvoiceId,
    this.invoiceNumber,
    this.cashierName,
    required this.subtotal,
    required this.discount,
    required this.total,
    this.totalProfit,
    required this.paymentMethod,
    this.customerId,
    this.customerName,
    double? paidAmount,
    this.returnedAmount = 0.0,
    double? remainingAmount,
    String? returnStatus,
    required this.isPaid,
    this.paidAt,
    required this.items,
    this.syncStatus = SyncStatus.synced,
    required this.createdAt,
    required this.updatedAt,
  }) : paidAmount = paidAmount ?? (isPaid ? total : 0.0),
       remainingAmount =
           remainingAmount ??
           (isPaid
               ? 0.0
               : (total - (paidAmount ?? 0.0) - returnedAmount).clamp(
                   0.0,
                   double.infinity,
                 )),
       returnStatus = (returnStatus != null && returnStatus.trim().isNotEmpty)
           ? returnStatus.trim()
           : 'None';

  final String localId;
  final int? serverId;
  final String clientInvoiceId;
  final String? invoiceNumber;
  final String? cashierName;
  final double subtotal;
  final double discount;
  final double total;
  final double? totalProfit;
  final String paymentMethod; // 'Cash' or 'Credit'
  final int? customerId;
  final String? customerName;
  final double paidAmount;
  final double returnedAmount;
  final double remainingAmount;
  final String returnStatus; // 'None' | 'Partial' | 'Full'
  final bool isPaid;
  final DateTime? paidAt;
  final List<InvoiceItemModel> items;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCredit => paymentMethod.toLowerCase() == 'credit';

  bool get isPartiallyReturned => returnStatus.toLowerCase() == 'partial';

  bool get isFullyReturned => returnStatus.toLowerCase() == 'full';

  bool get hasPartialPayment =>
      isCredit && !isPaid && paidAmount > 0 && remainingAmount > 0;

  bool get canReturnItems =>
      serverId != null &&
      syncStatus == SyncStatus.synced &&
      !isFullyReturned &&
      items.any((item) => item.id != null && item.returnableQuantity > 0);

  String get displayNumber =>
      (invoiceNumber != null && invoiceNumber!.trim().isNotEmpty)
      ? invoiceNumber!.trim()
      : '#${clientInvoiceId.substring(0, clientInvoiceId.length > 8 ? 8 : clientInvoiceId.length).toUpperCase()}';

  static String serverLocalId(int serverId) => 'inv_$serverId';

  factory InvoiceModel.createOffline({
    required List<InvoiceItemModel> items,
    required double discount,
    required String paymentMethod,
    int? customerId,
    String? customerName,
    String? cashierName,
    String? clientInvoiceId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final uniqueClientId =
        clientInvoiceId ?? 'INV-${timestamp.microsecondsSinceEpoch}';
    final subtotal = items.fold<double>(0.0, (sum, e) => sum + e.lineTotal);
    final safeDiscount = discount.clamp(0.0, subtotal);
    final total = subtotal - safeDiscount;
    final costTotal = items.fold<double>(
      0.0,
      (sum, e) => sum + ((e.unitCostPrice ?? 0.0) * e.quantity),
    );
    final isCreditPayment = paymentMethod.toLowerCase() == 'credit';
    final trimmedCustomer = customerName?.trim();

    return InvoiceModel(
      localId: 'local_inv_$uniqueClientId',
      serverId: null,
      clientInvoiceId: uniqueClientId,
      invoiceNumber: null,
      cashierName: cashierName,
      subtotal: subtotal,
      discount: safeDiscount,
      total: total,
      totalProfit: total - costTotal,
      paymentMethod: isCreditPayment ? 'Credit' : 'Cash',
      customerId: isCreditPayment ? customerId : null,
      customerName: (trimmedCustomer != null && trimmedCustomer.isNotEmpty)
          ? trimmedCustomer
          : null,
      paidAmount: isCreditPayment ? 0.0 : total,
      returnedAmount: 0.0,
      remainingAmount: isCreditPayment ? total : 0.0,
      returnStatus: 'None',
      isPaid: !isCreditPayment,
      paidAt: isCreditPayment ? null : timestamp,
      items: items,
      syncStatus: SyncStatus.pendingCreate,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  factory InvoiceModel.fromServerJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (e) => InvoiceItemModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
        : const <InvoiceItemModel>[];

    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now();
    final clientId = json['clientInvoiceId']?.toString().trim();
    final total = (json['total'] as num?)?.toDouble() ?? 0.0;
    final isPaid = json['isPaid'] == true;
    final paidAmount = (json['paidAmount'] as num?)?.toDouble();
    final returnedAmount = (json['returnedAmount'] as num?)?.toDouble() ?? 0.0;
    final remainingAmount = (json['remainingAmount'] as num?)?.toDouble();

    return InvoiceModel(
      localId: serverLocalId(id),
      serverId: id,
      clientInvoiceId: (clientId != null && clientId.isNotEmpty)
          ? clientId
          : 'SRV-$id',
      invoiceNumber: json['invoiceNumber']?.toString(),
      cashierName: json['cashierName']?.toString(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      total: total,
      totalProfit: (json['totalProfit'] as num?)?.toDouble(),
      paymentMethod: json['paymentMethod']?.toString() ?? 'Cash',
      customerId: (json['customerId'] as num?)?.toInt(),
      customerName: json['customerName']?.toString(),
      paidAmount: paidAmount,
      returnedAmount: returnedAmount,
      remainingAmount: remainingAmount,
      returnStatus: json['returnStatus']?.toString(),
      isPaid: isPaid,
      paidAt: DateTime.tryParse(json['paidAt']?.toString() ?? ''),
      items: parsedItems,
      syncStatus: SyncStatus.synced,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toServerCreateJson() => {
    'clientInvoiceId': clientInvoiceId,
    'discount': discount,
    'paymentMethod': paymentMethod,
    if (customerId != null) 'customerId': customerId,
    'customerName': customerName,
    'items': items.map((e) => e.toServerCreateJson()).toList(),
  };

  /// Encodes items along with extended invoice metadata so existing local tables
  /// persist partial payment & return fields without altering schema version.
  String get itemsEncodedJson => jsonEncode({
    'items': items.map((e) => e.toMap()).toList(),
    'meta': {
      'customerId': customerId,
      'paidAmount': paidAmount,
      'returnedAmount': returnedAmount,
      'remainingAmount': remainingAmount,
      'returnStatus': returnStatus,
    },
  });

  static List<InvoiceItemModel> decodeItemsJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (e) => InvoiceItemModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      if (decoded is Map && decoded['items'] is List) {
        return (decoded['items'] as List)
            .whereType<Map>()
            .map(
              (e) => InvoiceItemModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
    } catch (_) {
      // Ignore malformed JSON cleanly.
    }
    return const [];
  }

  static Map<String, dynamic> decodeMetaJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['meta'] is Map) {
        return Map<String, dynamic>.from(decoded['meta'] as Map);
      }
    } catch (_) {
      // Legacy list-only itemsJson has no meta envelope.
    }
    return const {};
  }

  Map<String, dynamic> toLocalMap() => {
    'localId': localId,
    'serverId': serverId,
    'clientInvoiceId': clientInvoiceId,
    'invoiceNumber': invoiceNumber,
    'cashierName': cashierName,
    'subtotal': subtotal,
    'discount': discount,
    'total': total,
    'totalProfit': totalProfit,
    'paymentMethod': paymentMethod,
    'customerId': customerId,
    'customerName': customerName,
    'paidAmount': paidAmount,
    'returnedAmount': returnedAmount,
    'remainingAmount': remainingAmount,
    'returnStatus': returnStatus,
    'isPaid': isPaid,
    'paidAt': paidAt?.toIso8601String(),
    'itemsJson': itemsEncodedJson,
    'syncStatus': syncStatus.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory InvoiceModel.fromLocalMap(Map<String, dynamic> map) {
    final rawItemsJson = map['itemsJson']?.toString() ?? '[]';
    final meta = decodeMetaJson(rawItemsJson);
    return InvoiceModel(
      localId: map['localId']?.toString() ?? '',
      serverId: (map['serverId'] as num?)?.toInt(),
      clientInvoiceId: map['clientInvoiceId']?.toString() ?? '',
      invoiceNumber: map['invoiceNumber']?.toString(),
      cashierName: map['cashierName']?.toString(),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      totalProfit: (map['totalProfit'] as num?)?.toDouble(),
      paymentMethod: map['paymentMethod']?.toString() ?? 'Cash',
      customerId:
          (map['customerId'] as num?)?.toInt() ??
          (meta['customerId'] as num?)?.toInt(),
      customerName: map['customerName']?.toString(),
      paidAmount:
          (map['paidAmount'] as num?)?.toDouble() ??
          (meta['paidAmount'] as num?)?.toDouble(),
      returnedAmount:
          (map['returnedAmount'] as num?)?.toDouble() ??
          (meta['returnedAmount'] as num?)?.toDouble() ??
          0.0,
      remainingAmount:
          (map['remainingAmount'] as num?)?.toDouble() ??
          (meta['remainingAmount'] as num?)?.toDouble(),
      returnStatus:
          map['returnStatus']?.toString() ?? meta['returnStatus']?.toString(),
      isPaid: map['isPaid'] == true,
      paidAt: DateTime.tryParse(map['paidAt']?.toString() ?? ''),
      items: decodeItemsJson(rawItemsJson),
      syncStatus: SyncStatus.fromName(map['syncStatus']?.toString()),
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  InvoiceModel copyWith({
    String? localId,
    int? serverId,
    String? invoiceNumber,
    int? customerId,
    double? paidAmount,
    double? returnedAmount,
    double? remainingAmount,
    String? returnStatus,
    bool? isPaid,
    DateTime? paidAt,
    List<InvoiceItemModel>? items,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return InvoiceModel(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      clientInvoiceId: clientInvoiceId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      cashierName: cashierName,
      subtotal: subtotal,
      discount: discount,
      total: total,
      totalProfit: totalProfit,
      paymentMethod: paymentMethod,
      customerId: customerId ?? this.customerId,
      customerName: customerName,
      paidAmount: paidAmount ?? this.paidAmount,
      returnedAmount: returnedAmount ?? this.returnedAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      returnStatus: returnStatus ?? this.returnStatus,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
      items: items ?? this.items,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
