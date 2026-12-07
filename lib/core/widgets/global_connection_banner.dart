import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../network/network_service.dart';
import '../theme/app_theme.dart';

class GlobalConnectionBanner extends StatelessWidget {
  const GlobalConnectionBanner({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkService>();

    return Obx(() {
      final isOffline = !network.isOnline.value;
      final isReconnected = !isOffline && network.justReconnected.value;
      final showBanner = isOffline || isReconnected;

      final backgroundColor = isOffline
          ? const Color(0xFFB45309)
          : AppTheme.successColor;
      final icon = isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded;
      final message = isOffline
          ? 'لا يوجد اتصال بالإنترنت — يتم الحفظ على الجهاز وستتم المزامنة تلقائياً عند عودة الاتصال'
          : 'تمت استعادة الاتصال بالإنترنت';

      return Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: showBanner
                ? Material(
                    color: backgroundColor,
                    child: SafeArea(
                      bottom: false,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon, color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                message,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: showBanner,
              child: child,
            ),
          ),
        ],
      );
    });
  }
}
