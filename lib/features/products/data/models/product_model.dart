import 'sync_status.dart';

export 'sync_status.dart';

class ProductModel {
  const ProductModel({
    required this.localId,
    this.serverId,
    required this.name,
    required this.price,
    this.syncStatus = SyncStatus.synced,
    required this.updatedAt,
  });

  final String localId;
  final int? serverId;
  final String name;
  final double price;
  final SyncStatus syncStatus;
  final DateTime updatedAt;

  int get id => serverId ?? 0;

  static String serverLocalId(int serverId) => 'server_$serverId';

  factory ProductModel.createLocal({
    required String name,
    required double price,
    String? localId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return ProductModel(
      localId: localId ?? 'local_${timestamp.microsecondsSinceEpoch}',
      serverId: null,
      name: name.trim(),
      price: price,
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

    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId.toString()) ?? 0;

    return ProductModel(
      localId: serverLocalId(parsedId),
      serverId: parsedId,
      name: rawName.toString(),
      price: rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice.toString()) ?? 0.0,
      syncStatus: SyncStatus.synced,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) =>
      ProductModel.fromServerJson(json);

  Map<String, dynamic> toServerCreateJson() {
    return {
      'name': name.trim(),
      'price': price,
    };
  }

  Map<String, dynamic> toServerUpdateJson() {
    return {
      'id': serverId,
      'name': name.trim(),
      'price': price,
    };
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'localId': localId,
      'serverId': serverId,
      'name': name,
      'price': price,
      'syncStatus': syncStatus.name,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProductModel.fromLocalMap(Map<String, dynamic> map) {
    final rawServerId = map['serverId'];
    final parsedServerId = rawServerId == null
        ? null
        : (rawServerId is num
              ? rawServerId.toInt()
              : int.tryParse(rawServerId.toString()));

    final rawPrice = map['price'] ?? 0;
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice.toString()) ?? 0.0;

    final rawUpdatedAt = map['updatedAt'];
    final parsedUpdatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ?? DateTime.now();

    return ProductModel(
      localId: map['localId']?.toString() ?? '',
      serverId: parsedServerId,
      name: map['name']?.toString() ?? '',
      price: parsedPrice,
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
    SyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      localId: localId ?? this.localId,
      serverId: clearServerId ? null : (serverId ?? this.serverId),
      name: name ?? this.name,
      price: price ?? this.price,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
