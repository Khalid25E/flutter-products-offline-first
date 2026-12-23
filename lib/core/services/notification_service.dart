import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';

enum AppNotificationType {
  lowStock,
  syncComplete,
  general;

  static AppNotificationType fromName(String? value) {
    for (final item in AppNotificationType.values) {
      if (item.name == value) return item;
    }
    return AppNotificationType.general;
  }
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.productKey,
  });

  final String id;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? productKey;

  AppNotificationItem copyWith({
    String? title,
    String? body,
    DateTime? createdAt,
    bool? isRead,
    String? productKey,
  }) {
    return AppNotificationItem(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      productKey: productKey ?? this.productKey,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.name,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
    if (productKey != null) 'productKey': productKey,
  };

  factory AppNotificationItem.fromMap(Map<String, dynamic> map) {
    return AppNotificationItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      type: AppNotificationType.fromName(map['type']?.toString()),
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isRead: map['isRead'] == true,
      productKey: map['productKey']?.toString(),
    );
  }
}

class NotificationService extends GetxService {
  NotificationService({
    GetStorage? storage,
    FlutterLocalNotificationsPlugin? plugin,
    this._enableNativePlugin = true,
    this._useMemoryStore = false,
  }) : _storage = _useMemoryStore ? null : (storage ?? GetStorage(boxName)),
       _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String boxName = 'notifications_box';
  static const String _itemsKey = 'items';
  static const String _itemsJsonKey = 'items_json';
  static const String _backupFileName = 'cashierak_notifications_v2.json';
  static const String _channelId = 'cashierak_alerts_channel';
  static const String _channelName = 'Cashierak Alerts';

  final GetStorage? _storage;
  final FlutterLocalNotificationsPlugin _plugin;
  final bool _enableNativePlugin;
  final bool _useMemoryStore;

  final notifications = <AppNotificationItem>[].obs;
  bool _pluginInitialized = false;
  int _notificationIdCounter = 100;
  String? _memoryJson;
  Future<void> _persistChain = Future<void>.value();

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  int get unreadCount => notifications.where((item) => !item.isRead).length;

  Future<NotificationService> init() async {
    await reloadFromStorage();
    if (_enableNativePlugin && !kIsWeb) {
      await _initLocalNotificationsPlugin();
    }
    return this;
  }

  Future<void> _initLocalNotificationsPlugin() async {
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings();
      const linuxSettings = LinuxInitializationSettings(
        defaultActionName: 'Open',
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: linuxSettings,
      );

      await _plugin.initialize(settings: settings);
      await requestPermission();

      _pluginInitialized = true;
    } catch (_) {
      _pluginInitialized = false;
    }
  }

  /// Requests runtime notification permissions for Android 13+ and iOS/macOS.
  Future<bool> requestPermission() async {
    if (!_enableNativePlugin || kIsWeb) return false;
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        return granted ?? false;
      }

      final iosPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        final granted = await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      final macPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macPlugin != null) {
        final granted = await macPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  List<AppNotificationItem> _decodeItemsList(dynamic raw) {
    final result = <AppNotificationItem>[];
    if (raw is! List) return result;
    for (final entry in raw) {
      if (entry is Map) {
        try {
          result.add(
            AppNotificationItem.fromMap(Map<String, dynamic>.from(entry)),
          );
        } catch (_) {
          // Skip malformed item without losing remaining valid notifications.
        }
      }
    }
    return result;
  }

  Future<File?> _backupFile() async {
    if (_useMemoryStore || kIsWeb || Get.testMode) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}${Platform.pathSeparator}$_backupFileName');
    } catch (_) {
      return null;
    }
  }

  /// Loads persisted notifications from isolated `notifications_box` and falls back
  /// to the atomic JSON backup file if the box was interrupted during a background kill.
  Future<void> reloadFromStorage() async {
    if (_useMemoryStore) {
      final rawJson = _memoryJson;
      if (rawJson != null && rawJson.isNotEmpty) {
        try {
          notifications.assignAll(_decodeItemsList(jsonDecode(rawJson)));
        } catch (_) {
          // Preserve in-memory items on decode failure.
        }
      }
      return;
    }

    List<AppNotificationItem> loaded = const [];

    try {
      final jsonStr = _storage?.read<String>(_itemsJsonKey);
      if (jsonStr != null && jsonStr.trim().isNotEmpty) {
        loaded = _decodeItemsList(jsonDecode(jsonStr));
      }
    } catch (_) {
      // Fall through to legacy key or atomic backup file.
    }

    if (loaded.isEmpty) {
      try {
        final legacyRaw = _storage?.read<dynamic>(_itemsKey);
        if (legacyRaw is List) {
          loaded = _decodeItemsList(legacyRaw);
        }
      } catch (_) {
        // Fall through to atomic backup file.
      }
    }

    if (loaded.isEmpty) {
      try {
        final file = await _backupFile();
        if (file != null && await file.exists()) {
          final content = await file.readAsString();
          if (content.trim().isNotEmpty) {
            loaded = _decodeItemsList(jsonDecode(content));
          }
        }
      } catch (_) {
        // Ignore backup read errors.
      }
    }

    if (loaded.isNotEmpty) {
      notifications.assignAll(loaded);
    }
  }

  Future<void> _persistNotifications() {
    final snapshot = notifications.take(50).map((e) => e.toMap()).toList();
    final encoded = jsonEncode(snapshot);

    if (_useMemoryStore) {
      _memoryJson = encoded;
      return Future<void>.value();
    }

    // Serialize all disk writes sequentially to prevent GetStorage RandomAccessFile lock races.
    _persistChain = _persistChain.then((_) async {
      try {
        await _storage?.write(_itemsJsonKey, encoded);
        await _storage?.save();
      } catch (_) {
        // Atomic backup file below guarantees durability even if GetStorage flush fails.
      }
      try {
        final file = await _backupFile();
        if (file != null) {
          final tmp = File('${file.path}.tmp');
          await tmp.writeAsString(encoded, flush: true);
          if (await file.exists()) {
            await file.delete();
          }
          await tmp.rename(file.path);
        }
      } catch (_) {
        // Ignore file backup errors in restricted environments.
      }
    });

    return _persistChain;
  }

  static String _normalizeKey(String productName, String? productKey) {
    final key = productKey?.trim();
    if (key != null && key.isNotEmpty) return key;
    return 'name:${productName.trim().toLowerCase()}';
  }

  Future<void> notifyLowStock({
    required String productName,
    required int stockQuantity,
    String? productKey,
  }) async {
    final title = 'notif_low_stock_title'.tr;
    final body = 'notif_low_stock_body'.trParams({
      'name': productName,
      'qty': '$stockQuantity',
    });
    final normalizedKey = _normalizeKey(productName, productKey);

    await _addAndShow(
      title: title,
      body: body,
      type: AppNotificationType.lowStock,
      productKey: normalizedKey,
    );
  }

  /// Removes a persisted low-stock alert once the product is restocked above its alert level.
  Future<void> resolveLowStockAlert({
    required String productName,
    String? productKey,
  }) async {
    final normalizedKey = _normalizeKey(productName, productKey);
    final nameKey = 'name:${productName.trim().toLowerCase()}';
    final before = notifications.length;
    notifications.removeWhere((item) {
      if (item.type != AppNotificationType.lowStock) return false;
      final itemKey = item.productKey;
      if (itemKey != null && (itemKey == normalizedKey || itemKey == nameKey)) {
        return true;
      }
      return item.body.contains('"$productName"') ||
          item.body.contains('«$productName»');
    });
    if (notifications.length != before) {
      await _persistNotifications();
    }
  }

  Future<void> notifySyncComplete({required int syncedChangesCount}) async {
    if (syncedChangesCount <= 0) return;

    final title = 'notif_sync_complete_title'.tr;
    final body = 'notif_sync_complete_body'.trParams({
      'count': '$syncedChangesCount',
    });

    await _addAndShow(
      title: title,
      body: body,
      type: AppNotificationType.syncComplete,
    );
  }

  Future<void> _addAndShow({
    required String title,
    required String body,
    required AppNotificationType type,
    String? productKey,
  }) async {
    if (type == AppNotificationType.lowStock && productKey != null) {
      final existingIdx = notifications.indexWhere(
        (item) =>
            item.type == AppNotificationType.lowStock &&
            item.productKey == productKey,
      );
      if (existingIdx != -1) {
        final updated = notifications[existingIdx].copyWith(
          title: title,
          body: body,
          createdAt: DateTime.now(),
          isRead: false,
        );
        notifications.removeAt(existingIdx);
        notifications.insert(0, updated);
      } else {
        notifications.insert(
          0,
          AppNotificationItem(
            id: 'notif_${DateTime.now().microsecondsSinceEpoch}',
            title: title,
            body: body,
            type: type,
            createdAt: DateTime.now(),
            productKey: productKey,
          ),
        );
      }
    } else {
      notifications.insert(
        0,
        AppNotificationItem(
          id: 'notif_${DateTime.now().microsecondsSinceEpoch}',
          title: title,
          body: body,
          type: type,
          createdAt: DateTime.now(),
          productKey: productKey,
        ),
      );
    }

    if (notifications.length > 50) {
      notifications.removeRange(50, notifications.length);
    }
    await _persistNotifications();

    if (_enableNativePlugin && _pluginInitialized && !kIsWeb) {
      try {
        const androidDetails = AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        );
        const details = NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        );
        _notificationIdCounter += 1;
        await _plugin.show(
          id: _notificationIdCounter,
          title: title,
          body: body,
          notificationDetails: details,
        );
      } catch (_) {
        // Notification history is still persisted locally even if native channel fails.
      }
    }
  }

  Future<void> markAsRead(String id) async {
    final index = notifications.indexWhere((item) => item.id == id);
    if (index == -1 || notifications[index].isRead) return;
    notifications[index] = notifications[index].copyWith(isRead: true);
    await _persistNotifications();
  }

  Future<void> markAllAsRead() async {
    if (notifications.isEmpty) return;
    final updated = notifications
        .map((item) => item.copyWith(isRead: true))
        .toList();
    notifications.assignAll(updated);
    await _persistNotifications();
  }

  Future<void> clearAll() async {
    notifications.clear();
    if (_useMemoryStore) {
      _memoryJson = '[]';
      return;
    }
    _persistChain = _persistChain.then((_) async {
      try {
        await _storage?.remove(_itemsKey);
        await _storage?.write(_itemsJsonKey, '[]');
        await _storage?.save();
      } catch (_) {
        // Ignore storage errors.
      }
      try {
        final file = await _backupFile();
        if (file != null && await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // Ignore file delete errors.
      }
    });
    await _persistChain;
  }
}
