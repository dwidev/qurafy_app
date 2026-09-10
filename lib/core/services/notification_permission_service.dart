import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationPermissionService {
  const NotificationPermissionService._();

  /// Request izin notifikasi di Android 13+ dan iOS
  static Future<void> requestNotificationPermission() async {
    if (kIsWeb) return;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final status = await Permission.notification.status;
        if (status.isDenied || status.isLimited) {
          final result = await Permission.notification.request();
          debugPrint('[NotificationPermission] Status: $result');
        }
      }
    } catch (e) {
      debugPrint(
        '[NotificationPermission] Error requesting notification permission: $e',
      );
    }
  }
}
