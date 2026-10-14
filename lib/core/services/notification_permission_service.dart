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

  /// Apakah izin notifikasi sudah diberikan di tingkat sistem.
  ///
  /// Izin ini bukan pilihan produk: punya izin tidak menyalakan pengingat,
  /// dan tidak punya izin berarti pengingat tidak mungkin tiba — dalam
  /// keadaan itu layar pengaturan mengarahkan pengguna ke pengaturan sistem
  /// alih-alih menyalakan sesuatu yang tidak akan datang.
  static Future<bool> isGranted() async {
    if (kIsWeb) return false;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        return await Permission.notification.isGranted;
      }
    } catch (e) {
      debugPrint('[NotificationPermission] Error reading status: $e');
    }

    return false;
  }

  /// Membuka pengaturan notifikasi aplikasi di sistem.
  static Future<void> openSystemSettings() async {
    if (kIsWeb) return;

    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('[NotificationPermission] Error opening settings: $e');
    }
  }
}
