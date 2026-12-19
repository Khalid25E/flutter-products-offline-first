import 'dart:convert';

import '../../../products/data/models/sync_status.dart';

class InvoiceItemModel {
  const InvoiceItemModel({
    this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.unitCostPrice,
    double? lineTotal,
  }) : lineTotal = lineTotal ?? (quantity * unitPrice);

  final int? productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double? unitCostPrice;
  final double lineTotal;

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final price = (json['unitPrice'] as num?)?.toDouble() ?? 0.0;
    return InvoiceItemModel(
      productId: (json['productId'] as num?)?.toInt(),
      productName: json['productName']?.toString() ?? '',
      quantity: qty,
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
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'unitCostPrice': unitCostPrice,
    'lineTotal': lineTotal,
  };
}

class InvoiceModel {
  const InvoiceModel({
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
    this.customerName,
    required this.isPaid,
    this.paidAt,
    required this.items,
    this.syncStatus = SyncStatus.synced,
    required this.createdAt,
    required this.updatedAt,
  });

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
  final String? customerName;
  final bool isPaid;
  final DateTime? paidAt;
  final List<InvoiceItemModel> items;
  final SyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCredit => paymentMethod.toLowerCase() == 'credit';

  String get displayNumber =>
      (invoiceNumber != null && invoiceNumber!.trim().isNotEmpty)
      ? invoiceNumber!.trim()
      : '#${clientInvoiceId.substring(0, clientInvoiceId.length > 8 ? 8 : clientInvoiceId.length).toUpperCase()}';

  static String serverLocalId(int serverId) => 'inv_$serverId';

  factory InvoiceModel.createOffline({
    required List<InvoiceItemModel> items,
    required double discount,
    required String paymentMethod,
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
      customerName: (trimmedCustomer != null && trimmedCustomer.isNotEmpty)
          ? trimmedCustomer
          : null,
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
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      totalProfit: (json['totalProfit'] as num?)?.toDouble(),
      paymentMethod: json['paymentMethod']?.toString() ?? 'Cash',
      customerName: json['customerName']?.toString(),
      isPaid: json['isPaid'] == true,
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
    'customerName': customerName,
    'items': items.map((e) => e.toServerCreateJson()).toList(),
  };

  String get itemsEncodedJson =>
      jsonEncode(items.map((e) => e.toMap()).toList());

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
    } catch (_) {
      // Ignore malformed JSON cleanly.
    }
    return const [];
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
    'customerName': customerName,
    'isPaid': isPaid,
    'paidAt': paidAt?.toIso8601String(),
    'itemsJson': itemsEncodedJson,
    'syncStatus': syncStatus.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory InvoiceModel.fromLocalMap(Map<String, dynamic> map) {
    final rawItemsJson = map['itemsJson']?.toString() ?? '[]';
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
      customerName: map['customerName']?.toString(),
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
    bool? isPaid,
    DateTime? paidAt,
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
      customerName: customerName,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
      items: items,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
