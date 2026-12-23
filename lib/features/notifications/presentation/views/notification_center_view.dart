import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';

class NotificationCenterView extends StatelessWidget {
  const NotificationCenterView({super.key});

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '${dateTime.year}/${dateTime.month}/${dateTime.day} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final service = Get.find<NotificationService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('notifications_title'.tr),
        actions: [
          Obx(() {
            if (service.notifications.isEmpty) return const SizedBox.shrink();
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (service.unreadCount > 0)
                  IconButton(
                    tooltip: 'mark_all_read'.tr,
                    onPressed: service.markAllAsRead,
                    icon: const Icon(Icons.done_all_rounded),
                  ),
                IconButton(
                  tooltip: 'clear_notifications'.tr,
                  onPressed: () => _confirmClearAll(context, service),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              ],
            );
          }),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
        if (service.notifications.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 42,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'no_notifications_title'.tr,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'no_notifications_subtitle'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: service.notifications.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = service.notifications[index];
            final (Color color, IconData icon) = switch (item.type) {
              AppNotificationType.lowStock => (
                AppTheme.warningColor,
                Icons.warning_amber_rounded,
              ),
              AppNotificationType.syncComplete => (
                AppTheme.successColor,
                Icons.cloud_done_rounded,
              ),
              AppNotificationType.general => (
                colorScheme.primary,
                Icons.notifications_active_outlined,
              ),
            };

            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => service.markAsRead(item.id),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: item.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.body,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _formatTime(item.createdAt),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    NotificationService service,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('clear_notifications'.tr),
        content: Text('clear_notifications_confirm'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(96, 42),
            ),
            child: Text('delete'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await service.clearAll();
    }
  }
}
