import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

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
  });

  final String id;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool isRead;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.name,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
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
    );
  }
}

class NotificationService extends GetxService {
  NotificationService({
    GetStorage? storage,
    FlutterLocalNotificationsPlugin? plugin,
    this._enableNativePlugin = true,
  }) : _storage = storage ?? GetStorage(boxName),
       _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String boxName = 'notifications_box';
  static const String _itemsKey = 'items';
  static const String _channelId = 'cashierak_alerts_channel';
  static const String _channelName = 'Cashierak Alerts';

  final GetStorage _storage;
  final FlutterLocalNotificationsPlugin _plugin;
  final bool _enableNativePlugin;

  final notifications = <AppNotificationItem>[].obs;
  bool _pluginInitialized = false;
  int _notificationIdCounter = 100;

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  int get unreadCount => notifications.where((item) => !item.isRead).length;

  Future<NotificationService> init() async {
    _loadStoredNotifications();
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

  void _loadStoredNotifications() {
    try {
      final raw = _storage.read<dynamic>(_itemsKey);
      if (raw is List) {
        final loaded = raw
            .whereType<Map>()
            .map(
              (item) =>
                  AppNotificationItem.fromMap(Map<String, dynamic>.from(item)),
            )
            .toList();
        notifications.assignAll(loaded);
      }
    } catch (_) {
      notifications.clear();
    }
  }

  Future<void> _persistNotifications() async {
    try {
      final trimmed = notifications.take(50).map((e) => e.toMap()).toList();
      await _storage.write(_itemsKey, trimmed);
    } catch (_) {
      // Ignore storage persistence failures in isolated test environments.
    }
  }

  Future<void> notifyLowStock({
    required String productName,
    required int stockQuantity,
  }) async {
    final title = 'notif_low_stock_title'.tr;
    final body = 'notif_low_stock_body'.trParams({
      'name': productName,
      'qty': '$stockQuantity',
    });

    await _addAndShow(
      title: title,
      body: body,
      type: AppNotificationType.lowStock,
    );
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
  }) async {
    final item = AppNotificationItem(
      id: 'notif_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
    );

    notifications.insert(0, item);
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
    await _persistNotifications();
  }
}
