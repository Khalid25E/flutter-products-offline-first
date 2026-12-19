import '../../../products/data/models/sync_status.dart';

class CategoryModel {
  const CategoryModel({
    required this.localId,
    this.serverId,
    required this.name,
    this.syncStatus = SyncStatus.synced,
    required this.updatedAt,
  });

  final String localId;
  final int? serverId;
  final String name;
  final SyncStatus syncStatus;
  final DateTime updatedAt;

  static String serverLocalId(int serverId) => 'cat_$serverId';

  factory CategoryModel.createLocal({
    required String name,
    String? localId,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return CategoryModel(
      localId: localId ?? 'local_cat_${timestamp.microsecondsSinceEpoch}',
      serverId: null,
      name: name.trim(),
      syncStatus: SyncStatus.pendingCreate,
      updatedAt: timestamp,
    );
  }

  factory CategoryModel.fromServerJson(
    Map<String, dynamic> json, {
    DateTime? updatedAt,
  }) {
    final rawId = json['id'] ?? json['Id'] ?? 0;
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId.toString()) ?? 0;
    final rawName = json['name'] ?? json['Name'] ?? '';

    return CategoryModel(
      localId: serverLocalId(parsedId),
      serverId: parsedId,
      name: rawName.toString().trim(),
      syncStatus: SyncStatus.synced,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toServerUpsertJson() => {'name': name.trim()};

  Map<String, dynamic> toLocalMap() {
    return {
      'localId': localId,
      'serverId': serverId,
      'name': name,
      'syncStatus': syncStatus.name,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CategoryModel.fromLocalMap(Map<String, dynamic> map) {
    final rawServerId = map['serverId'];
    final parsedServerId = rawServerId == null
        ? null
        : (rawServerId is num
              ? rawServerId.toInt()
              : int.tryParse(rawServerId.toString()));

    final rawUpdatedAt = map['updatedAt'];
    final parsedUpdatedAt = rawUpdatedAt is DateTime
        ? rawUpdatedAt
        : DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ?? DateTime.now();

    return CategoryModel(
      localId: map['localId']?.toString() ?? '',
      serverId: parsedServerId,
      name: map['name']?.toString() ?? '',
      syncStatus: SyncStatus.fromName(map['syncStatus']?.toString()),
      updatedAt: parsedUpdatedAt,
    );
  }

  CategoryModel copyWith({
    String? localId,
    int? serverId,
    bool clearServerId = false,
    String? name,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return CategoryModel(
      localId: localId ?? this.localId,
      serverId: clearServerId ? null : (serverId ?? this.serverId),
      name: name ?? this.name,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
